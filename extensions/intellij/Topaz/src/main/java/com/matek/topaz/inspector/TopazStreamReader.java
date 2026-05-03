package com.matek.topaz.inspector;

import com.matek.topaz.protocol.TIPPacket;

import java.io.EOFException;
import java.io.IOException;
import java.io.InputStream;

public class TopazStreamReader {
    public static TIPPacket read(InputStream in) throws IOException {

        byte[] header = readExact(in, TIPPacket.METADATA_SIZE);

        TIPPacket p = TIPPacket.fromHeader(header, null);

        if (p.contentLength > 0) {
            p.content = readExact(in, (int) p.contentLength);
        } else {
            p.content = new byte[0];
        }

        return p;
    }

    private static byte[] readExact(InputStream in, int len) throws IOException {
        byte[] buf = new byte[len];
        int off = 0;

        while (off < len) {
            int r = in.read(buf, off, len - off);
            if (r == -1)
                throw new EOFException();
            off += r;
        }

        return buf;
    }
}
