package com.matek.topaz.protocol;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;

public class TIPPacket {
    public int signature;        // UInt32
    public int version;          // UInt32
    public TIPCommand command;   // enum
    public byte flags;           // UInt8
    public long contentLength;   // UInt64
    public byte[] content;       // RawByteString

    public static final int SIGNATURE = 0x7162E69F;
    public static final int DEFAULT_VERSION = 20260001;
    public static int VERSION = DEFAULT_VERSION;
    public static final int METADATA_SIZE = 18;

    public TIPPacket(TIPCommand command, byte flags, byte[] content) {
        this.signature = SIGNATURE;
        this.version = VERSION;
        this.command = command;
        this.flags = flags;
        this.content = content;
        this.contentLength = content != null ? content.length : 0;
    }

    public TIPPacket() {
    }

    public TIPPacketResponseKind getKind() {
        return (flags & 0x01) != 0
                ? TIPPacketResponseKind.RESPONSE
                : TIPPacketResponseKind.REQUEST;
    }

    public void setKind(TIPPacketResponseKind kind) {
        if (kind == TIPPacketResponseKind.RESPONSE)
            flags |= 0x01;
        else
            flags &= ~0x01;
    }

    public void init() {
        this.signature = SIGNATURE;
        this.version = VERSION;
        this.command = TIPCommand.CMD_EMPTY;
        this.flags = 0;
        this.contentLength = 0;
        this.content = new byte[0];
    }

    public boolean isValid() {
        return signature == SIGNATURE && version >= VERSION;
    }

    public byte[] toBytes() {
        ByteBuffer buf = ByteBuffer
                .allocate(METADATA_SIZE + (int) contentLength)
                .order(ByteOrder.LITTLE_ENDIAN);

        buf.putInt(signature);
        buf.putInt(version);

        buf.put((byte) command.ordinal());
        buf.put(flags);
        buf.putLong(contentLength);

        if (content != null)
            buf.put(content);

        return buf.array();
    }

    public static TIPPacket fromHeader(byte[] header, ByteBuffer buf) {
        if (buf == null)
            buf = ByteBuffer.wrap(header).order(ByteOrder.LITTLE_ENDIAN);

        TIPPacket p = new TIPPacket();

        p.signature = buf.getInt();
        p.version = buf.getInt();
        int cmd = Byte.toUnsignedInt(buf.get());
        p.command = TIPCommand.fromInt(cmd);
        p.flags = buf.get();
        p.contentLength = buf.getLong();
        p.content = null;

        return p;
    }

    public static TIPPacket fromBytes(byte[] data) {
        ByteBuffer buf = ByteBuffer.wrap(data).order(ByteOrder.LITTLE_ENDIAN);

        TIPPacket p = fromHeader(data, buf);

        if (p.contentLength > 0) {
            p.content = new byte[(int) p.contentLength];
            buf.get(p.content);
        } else {
            p.content = new byte[0];
        }

        return p;
    }
}
