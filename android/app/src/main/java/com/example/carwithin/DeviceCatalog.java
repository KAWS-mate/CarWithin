package com.example.carwithin;

/** Name families suggest a protocol; the P2P controller still verifies the full selected identity. */
public final class DeviceCatalog {
    private DeviceCatalog() {}
    public static boolean ninebotCandidate(String name) {
        return name!=null && name.matches("DIRECT-9c4h[A-Za-z0-9]{4,16}");
    }
    public static boolean zeehoCandidate(String name) {
        return name!=null && name.matches("ZEEHO-[A-Fa-f0-9]{6}");
    }
    public static boolean tailingCandidate(String name) {
        return name!=null && name.matches("TL-DASH-[A-Fa-f0-9]{6}");
    }
    /** Honda China dashes: DIRECT-go-SDH-xxxxxx (NS150LA), DIRECT-go-NWG150-xxxxxx (NWG150),
     *  DIRECT-LA-xxxxxx (NS125LA). Only a hint — the PXC identity reply is the real check. */
    public static boolean hondaCandidate(String name) {
        return name!=null && name.matches("DIRECT-(?:go-[A-Za-z0-9]{2,12}-[A-Fa-f0-9]{6}|LA-[A-Za-z0-9]{6})");
    }
}
