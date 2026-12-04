package br.com.rfsistemas.sistemamr;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.database.Cursor;
import android.database.MatrixCursor;
import android.net.Uri;
import android.os.ParcelFileDescriptor;
import android.provider.OpenableColumns;
import java.io.File;
import java.io.FileNotFoundException;

/* v308: entrega ao WhatsApp, só para leitura, os arquivos baixados para compartilhar (pasta cache/compartilhar). */
public class Arquivos extends ContentProvider {
    static final String AUT = "br.com.rfsistemas.sistemamr.arquivos";
    File arq(Uri u) throws FileNotFoundException {
        File dir = new File(getContext().getCacheDir(), "compartilhar");
        File f = new File(dir, u.getLastPathSegment() == null ? "" : u.getLastPathSegment());
        try { if (!f.getCanonicalPath().startsWith(dir.getCanonicalPath() + File.separator) || !f.exists()) throw new FileNotFoundException(); }
        catch (java.io.IOException e) { throw new FileNotFoundException(); }
        return f;
    }
    @Override public boolean onCreate() { return true; }
    @Override public ParcelFileDescriptor openFile(Uri u, String modo) throws FileNotFoundException {
        return ParcelFileDescriptor.open(arq(u), ParcelFileDescriptor.MODE_READ_ONLY);
    }
    @Override public Cursor query(Uri u, String[] p, String s, String[] a, String o) {
        try { File f = arq(u); MatrixCursor c = new MatrixCursor(new String[]{ OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE });
            c.addRow(new Object[]{ f.getName(), f.length() }); return c; } catch (Exception e) { return null; }
    }
    @Override public String getType(Uri u) { String n = String.valueOf(u.getLastPathSegment()).toLowerCase(); return n.endsWith(".pdf") ? "application/pdf" : "application/octet-stream"; }
    @Override public Uri insert(Uri u, ContentValues v) { return null; }
    @Override public int delete(Uri u, String s, String[] a) { return 0; }
    @Override public int update(Uri u, ContentValues v, String s, String[] a) { return 0; }
}
