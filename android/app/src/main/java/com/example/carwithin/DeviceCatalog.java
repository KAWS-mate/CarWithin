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
    /**
     * Honda China dashes. Two different names show up and both must match:
     * <ul>
     *   <li>the hotspot SSID: {@code DIRECT-go-SDH-xxxxxx} (NS150LA), {@code DIRECT-go-NWG150-xxxxxx},
     *       {@code DIRECT-LA-xxxxxx} (NS125LA);</li>
     *   <li>the Wi-Fi Direct <em>device</em> name, which drops the {@code DIRECT-go-} prefix:
     *       {@code NWG150-C885B9} — confirmed on an NWG150 in the field.</li>
     * </ul>
     * Still only a hint; the PXC identity reply is the real check.
     */
    public static boolean hondaCandidate(String name) {
        if(name==null)return false;
        if(name.matches("DIRECT-go-[A-Za-z0-9]{2,12}-[A-Fa-f0-9]{6}"))return true;
        if(name.matches("DIRECT-LA-[A-Za-z0-9]{6}"))return true;
        return name.matches("(?:NWG|NS|SDH|WH|HONDA)[A-Za-z0-9]{0,8}-[A-Fa-f0-9]{6}");
    }
}
