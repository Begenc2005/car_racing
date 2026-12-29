// Installer helper: unpacks the game data (one zstd stream) out of the setup program itself or out of MeridianRush-1..N.bin beside it.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <commctrl.h>
#include <stdint.h>
#include <string.h>
#define ZSTD_STATIC_LINKING_ONLY
#include "zstandard-0.26.0/zstd/zstd.h"
typedef struct _stack_t { struct _stack_t *next; WCHAR text[1]; } stack_t;
static int g_size; static stack_t **g_top;
static int pop(WCHAR *o) { stack_t *t; if (!g_top || !*g_top) return 0; t = *g_top; lstrcpynW(o, t->text, g_size); *g_top = t->next; GlobalFree((HGLOBAL)t); return 1; }
static void push(const WCHAR *s) { stack_t *t = (stack_t *)GlobalAlloc(GPTR, sizeof(stack_t) + g_size * sizeof(WCHAR)); lstrcpynW(t->text, s, g_size); t->next = *g_top; *g_top = t; }
static uint64_t num(const WCHAR **p) { uint64_t v = 0; while (**p >= '0' && **p <= '9') v = v * 10 + (*(*p)++ - '0'); return v; }
#define TAG "MRPAYLD1"
typedef struct { WCHAR dir[1024], exe[1024], bad[128]; HANDLE f; int part, single; uint64_t left; } src_t;
static uint64_t fsize(HANDLE f) { LARGE_INTEGER z; z.QuadPart = 0; GetFileSizeEx(f, &z); return (uint64_t)z.QuadPart; }
static HANDLE rd(const WCHAR *p) { return CreateFileW(p, GENERIC_READ, FILE_SHARE_READ, 0, OPEN_EXISTING, FILE_FLAG_SEQUENTIAL_SCAN, 0); }
static void partname(src_t *s, int n, WCHAR *o) { wsprintfW(o, L"%s\\MeridianRush-%d.bin", s->dir, n); }
// payload inside the exe? trailer = u64 start, u64 length, 8 byte tag at the very end
static int open_src(src_t *s, const WCHAR *exe) {
	memset(s, 0, sizeof *s); s->f = INVALID_HANDLE_VALUE; lstrcpynW(s->exe, exe, 1023); lstrcpynW(s->dir, exe, 1023); WCHAR *q = s->dir + lstrlenW(s->dir); while (q > s->dir && *q != '\\') q--; *q = 0;
	HANDLE f = rd(exe); if (f == INVALID_HANDLE_VALUE) return 0;
	LARGE_INTEGER o; char t[24]; DWORD n = 0; o.QuadPart = (LONGLONG)fsize(f) - 24; SetFilePointerEx(f, o, 0, FILE_BEGIN);
	if (ReadFile(f, t, 24, &n, 0) && n == 24 && !memcmp(t + 16, TAG, 8)) { uint64_t a, l; memcpy(&a, t, 8); memcpy(&l, t + 8, 8); o.QuadPart = (LONGLONG)a; if (a + l + 24 != fsize(f)) { CloseHandle(f); lstrcpyW(s->bad, L"MeridianRush-Setup.exe"); return 0; } SetFilePointerEx(f, o, 0, FILE_BEGIN); s->f = f; s->left = l; s->single = 1; return 1; }
	CloseHandle(f); return 1;
}
static DWORD get(src_t *s, void *b, DWORD n) {
	DWORD k = 0;
	if (s->single) { if (!s->left) return 0; if (n > s->left) n = (DWORD)s->left; if (!ReadFile(s->f, b, n, &k, 0)) return 0; s->left -= k; return k; }
	for (;;) {
		if (s->f == INVALID_HANDLE_VALUE) { WCHAR p[1200]; partname(s, ++s->part, p); s->f = rd(p); if (s->f == INVALID_HANDLE_VALUE) return 0; }
		if (ReadFile(s->f, b, n, &k, 0) && k) return k;
		CloseHandle(s->f); s->f = INVALID_HANDLE_VALUE;
	}
}
#define ENTRY(nm) __declspec(dllexport) void __cdecl nm(HWND wnd, int ss, WCHAR *vars, stack_t **top, void *extra)
// check "setup.exe" "size1,size2,.." -> "ok" or the name of the file that is missing / incomplete
ENTRY(check) {
	(void)wnd; (void)vars; (void)extra; g_size = ss; g_top = top; WCHAR *exe = GlobalAlloc(GPTR, ss * 2), *sz = GlobalAlloc(GPTR, ss * 2); pop(exe); pop(sz); src_t *s = GlobalAlloc(GPTR, sizeof *s); const WCHAR *p = sz; int n = 0; WCHAR r[64]; lstrcpyW(r, L"ok");
	if (!open_src(s, exe)) lstrcpyW(r, L"MeridianRush-Setup.exe");
	else if (!s->single) while (*p) { uint64_t w = num(&p); if (*p == ',') p++; WCHAR q[1200]; partname(s, ++n, q); HANDLE f = rd(q); uint64_t z = f == INVALID_HANDLE_VALUE ? 0 : fsize(f); if (f != INVALID_HANDLE_VALUE) CloseHandle(f); if (z != w) { wsprintfW(r, L"MeridianRush-%d.bin", n); break; } }
	if (s->f != INVALID_HANDLE_VALUE) CloseHandle(s->f);
	push(r); GlobalFree(exe); GlobalFree(sz); GlobalFree(s);
}
static void step(HWND bar, uint64_t a, uint64_t b) { if (bar && b) { LRESULT hi = SendMessageW(bar, PBM_GETRANGE, FALSE, 0); SendMessageW(bar, PBM_SETPOS, (WPARAM)(a * (uint64_t)hi / b), 0); } }
// unpack "setup.exe" "target folder" progress-bar-handle -> "ok" / "data" (damaged) / "disk" (cannot write)
ENTRY(unpack) {
	(void)wnd; (void)vars; (void)extra; g_size = ss; g_top = top; WCHAR *exe = GlobalAlloc(GPTR, ss * 2), *dst = GlobalAlloc(GPTR, ss * 2), h[64]; pop(exe); pop(dst); pop(h); const WCHAR *hp = h; HWND bar = (HWND)(UINT_PTR)num(&hp);
	src_t *s = GlobalAlloc(GPTR, sizeof *s); const WCHAR *res = L"data"; ZSTD_DCtx *d = ZSTD_createDCtx(); size_t BIN = 1 << 20, BOUT = 4 << 20; char *in = VirtualAlloc(0, BIN, MEM_COMMIT, PAGE_READWRITE), *out = VirtualAlloc(0, BOUT, MEM_COMMIT, PAGE_READWRITE);
	if (!open_src(s, exe) || !d || !in || !out) goto end;
	ZSTD_DCtx_setParameter(d, ZSTD_d_windowLogMax, 27);
	{
		ZSTD_inBuffer ib = {in, 0, 0}; char head[4096]; size_t hn = 0, need = 16; int st = 0; uint32_t cnt = 0, at = 0; uint64_t left = 0, total = 0, done = 0; struct { uint64_t z; WCHAR n[64]; } *F = 0; HANDLE w = INVALID_HANDLE_VALUE; size_t r = 1; int eof = 0, fin = 0;
		for (;;) {
			if (ib.pos == ib.size && !eof) { DWORD k = get(s, in, (DWORD)BIN); if (!k) eof = 1; ib.size = k; ib.pos = 0; }
			ZSTD_outBuffer ob = {out, BOUT, 0}; r = ZSTD_decompressStream(d, &ob, &ib); if (ZSTD_isError(r)) goto close; if (!r) fin = 1;
			if (!ob.pos && eof) { break; }
			size_t o = 0;
			while (o < ob.pos) {
				if (st < 2) {      // directory: "MRPK" count total | (size, 64 byte name) * count
					size_t k = need - hn; if (k > ob.pos - o) k = ob.pos - o; memcpy(head + hn, out + o, k); hn += k; o += k; if (hn < need) break;
					if (st == 0) { if (memcmp(head, "MRPK", 4)) goto close; memcpy(&cnt, head + 4, 4); memcpy(&total, head + 8, 8); if (!cnt || cnt > 50) goto close; need = 16 + cnt * 72; st = 1; }
					else { F = GlobalAlloc(GPTR, sizeof(*F) * cnt); for (uint32_t i = 0; i < cnt; i++) { memcpy(&F[i].z, head + 16 + i * 72, 8); char *nm = head + 24 + i * 72; for (int c = 0; c < 63 && nm[c]; c++) { if (nm[c] == '\\' || nm[c] == '/' || nm[c] == ':') goto close; F[i].n[c] = nm[c]; } } st = 2; }
					continue;
				}
				if (w == INVALID_HANDLE_VALUE) { if (at >= cnt) goto close; WCHAR p[1200]; wsprintfW(p, L"%s\\%s", dst, F[at].n); left = F[at].z; w = CreateFileW(p, GENERIC_WRITE, 0, 0, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0); if (w == INVALID_HANDLE_VALUE) { res = L"disk"; goto close; } }
				DWORD k = (DWORD)(ob.pos - o < left ? ob.pos - o : left), g = 0; if (k && (!WriteFile(w, out + o, k, &g, 0) || g != k)) { res = L"disk"; goto close; }
				o += k; left -= k; done += k; if (!left) { CloseHandle(w); w = INVALID_HANDLE_VALUE; at++; }
			}
			step(bar, done, total);
		}
		if (fin && st == 2 && at == cnt && done == total) res = L"ok";
	close:
		if (w != INVALID_HANDLE_VALUE) CloseHandle(w);
		if (F) GlobalFree(F);
	}
end:
	if (s->f != INVALID_HANDLE_VALUE) CloseHandle(s->f);
	if (in) VirtualFree(in, 0, MEM_RELEASE);
	if (out) VirtualFree(out, 0, MEM_RELEASE);
	ZSTD_freeDCtx(d); push(res); GlobalFree(s); GlobalFree(exe); GlobalFree(dst);
}
BOOL WINAPI DllMain(HINSTANCE a, DWORD b, LPVOID c) { (void)a; (void)b; (void)c; return TRUE; }
