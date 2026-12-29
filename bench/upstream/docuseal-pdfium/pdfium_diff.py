# Prints one line per PDF: page count, per-page size/rotation/annot count, rendered RGBA sha256, text sha256,
# and form field values. Run once per libpdfium.so and diff the outputs.
import ctypes, hashlib, sys, os

lib = ctypes.CDLL(sys.argv[1])
c = ctypes
lib.FPDF_InitLibrary()
lib.FPDF_LoadDocument.restype = c.c_void_p
lib.FPDF_LoadDocument.argtypes = [c.c_char_p, c.c_char_p]
lib.FPDF_LoadPage.restype = c.c_void_p
lib.FPDF_LoadPage.argtypes = [c.c_void_p, c.c_int]
lib.FPDF_GetPageCount.argtypes = [c.c_void_p]
lib.FPDF_GetPageWidthF.restype = c.c_float
lib.FPDF_GetPageWidthF.argtypes = [c.c_void_p]
lib.FPDF_GetPageHeightF.restype = c.c_float
lib.FPDF_GetPageHeightF.argtypes = [c.c_void_p]
lib.FPDFPage_GetRotation.argtypes = [c.c_void_p]
lib.FPDFPage_GetAnnotCount.argtypes = [c.c_void_p]
lib.FPDFBitmap_Create.restype = c.c_void_p
lib.FPDFBitmap_Create.argtypes = [c.c_int, c.c_int, c.c_int]
lib.FPDFBitmap_FillRect.argtypes = [c.c_void_p, c.c_int, c.c_int, c.c_int, c.c_int, c.c_ulong]
lib.FPDFBitmap_GetBuffer.restype = c.c_void_p
lib.FPDFBitmap_GetBuffer.argtypes = [c.c_void_p]
lib.FPDFBitmap_GetStride.argtypes = [c.c_void_p]
lib.FPDFBitmap_Destroy.argtypes = [c.c_void_p]
lib.FPDF_RenderPageBitmap.argtypes = [c.c_void_p, c.c_void_p, c.c_int, c.c_int, c.c_int, c.c_int, c.c_int, c.c_int]
lib.FPDFText_LoadPage.restype = c.c_void_p
lib.FPDFText_LoadPage.argtypes = [c.c_void_p]
lib.FPDFText_CountChars.argtypes = [c.c_void_p]
lib.FPDFText_GetText.argtypes = [c.c_void_p, c.c_int, c.c_int, c.c_void_p]
lib.FPDFText_ClosePage.argtypes = [c.c_void_p]
lib.FPDF_ClosePage.argtypes = [c.c_void_p]
lib.FPDF_CloseDocument.argtypes = [c.c_void_p]
lib.FPDF_GetLastError.restype = c.c_ulong

for path in sys.argv[2:]:
    doc = lib.FPDF_LoadDocument(path.encode(), None)
    name = os.path.basename(path)
    if not doc:
        print(name, "load-error", lib.FPDF_GetLastError())
        continue
    n = lib.FPDF_GetPageCount(doc)
    out = [name, f"pages={n}"]
    for i in range(min(n, 5)):
        page = lib.FPDF_LoadPage(doc, i)
        w, h = lib.FPDF_GetPageWidthF(page), lib.FPDF_GetPageHeightF(page)
        rot, annots = lib.FPDFPage_GetRotation(page), lib.FPDFPage_GetAnnotCount(page)
        bw, bh = max(1, int(w)), max(1, int(h))
        bmp = lib.FPDFBitmap_Create(bw, bh, 1)
        lib.FPDFBitmap_FillRect(bmp, 0, 0, bw, bh, 0xFFFFFFFF)
        lib.FPDF_RenderPageBitmap(bmp, page, 0, 0, bw, bh, 0, 0x01 | 0x10)
        buf = c.string_at(lib.FPDFBitmap_GetBuffer(bmp), lib.FPDFBitmap_GetStride(bmp) * bh)
        lib.FPDFBitmap_Destroy(bmp)
        tp = lib.FPDFText_LoadPage(page)
        nc = lib.FPDFText_CountChars(tp)
        tb = c.create_string_buffer((nc + 1) * 2)
        lib.FPDFText_GetText(tp, 0, nc, tb)
        lib.FPDFText_ClosePage(tp)
        lib.FPDF_ClosePage(page)
        out.append(f"p{i}:{w:.1f}x{h:.1f} r{rot} a{annots} px={hashlib.sha256(buf).hexdigest()[:12]} "
                   f"txt={nc}/{hashlib.sha256(tb.raw).hexdigest()[:12]}")
    lib.FPDF_CloseDocument(doc)
    print(" ".join(out))
