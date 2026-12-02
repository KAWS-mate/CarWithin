package com.example.carwithin;

import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.os.Build;

/**
 * Which on-phone car-link app plays the CarLife "mobile device" role, and how it wants to be started.
 *
 * <p>CarWithin is the head unit: it dials the CarLife ports that the phone's own car-link app
 * listens on. That component differs per ROM, and so does the way it is brought up:
 * <ul>
 *   <li><b>OPPO Car+</b> exposes {@code com.oplus.ocar.CarlifeActivity}; it opens all seven ports up
 *       front and negotiates CarLife 4.0.</li>
 *   <li><b>Xiaomi CarWith</b> ({@code com.miui.carlink}, verified against 4.0.23-20261016) exposes the
 *       exported {@code com.miui.carlink.castfwk.usb.CarlifeAdbActivity}. Despite the "Adb" in the
 *       name a plain {@code startActivity} is enough - no root, no adb client, no system signature.
 *       CarWith keeps VIDEO/MEDIA closed until it has seen the head unit's version, and negotiates
 *       CarLife 4.1.</li>
 * </ul>
 *
 * <p>Detection is only a hint: the ports are bound by whichever app actually listens, so a wrong
 * guess surfaces as a connect timeout instead of silently corrupting a session. MIUI additionally
 * drops the CarWith entry silently unless "background pop-up" (后台弹出界面) is allowed for
 * CarWithin, which looks exactly like a head unit that never sees port 7240.
 */
public final class CarLifeHost {

    /** ROM families this build knows how to bring up. */
    public enum Brand {
        /** Verified upstream on OPPO PHB110 / Car+ 8.6.8. */
        OPPO("OPPO Car+", "com.oplus.ocar", "com.oplus.ocar.CarlifeActivity", 4, 0, false, false),
        /** Verified against CarWith 4.0.23-20261016 on HyperOS. */
        XIAOMI("小米 CarWith", "com.miui.carlink", "com.miui.carlink.castfwk.usb.CarlifeAdbActivity", 4, 1, true, true),
        /** Any other ROM: launch whatever Baidu CarLife component is installed and keep 4.0 framing. */
        GENERIC("系统车联", null, null, 4, 0, false, false);

        private final String label;
        private final String packageName;
        private final String activityName;
        private final int protocolMajor;
        private final int protocolMinor;
        private final boolean deferredChannels;
        private final boolean officialDeviceInfo;

        Brand(String label, String packageName, String activityName, int protocolMajor, int protocolMinor,
              boolean deferredChannels, boolean officialDeviceInfo) {
            this.label = label;
            this.packageName = packageName;
            this.activityName = activityName;
            this.protocolMajor = protocolMajor;
            this.protocolMinor = protocolMinor;
            this.deferredChannels = deferredChannels;
            this.officialDeviceInfo = officialDeviceInfo;
        }
    }

    /** CarLife components other ROMs ship; used only when no known vendor app is present. */
    private static final String[] GENERIC_CANDIDATES = {
            "com.baidu.carlife.xiaomi",
            "com.baidu.carlife",
            "com.samsung.android.carlink",
            "com.samsung.android.smartcarlink",
            "com.baidu.carlife.samsung",
            "com.baidu.carlife.honor",
    };

    private static final CarLifeHost GENERIC = new CarLifeHost(Brand.GENERIC, null);

    private final Brand brand;
    private final String launchPackage;

    private CarLifeHost(Brand brand, String launchPackage) {
        this.brand = brand;
        this.launchPackage = launchPackage;
    }

    public static CarLifeHost generic() {
        return GENERIC;
    }

    /** Known vendor app first, then any installed Baidu CarLife component, then a do-nothing host. */
    public static CarLifeHost detect(Context context) {
        if (context == null) return GENERIC;
        for (Brand brand : new Brand[]{Brand.OPPO, Brand.XIAOMI}) {
            if (installed(context, brand.packageName)) return new CarLifeHost(brand, brand.packageName);
        }
        for (String candidate : GENERIC_CANDIDATES) {
            if (installed(context, candidate)) return new CarLifeHost(Brand.GENERIC, candidate);
        }
        return GENERIC;
    }

    private static boolean installed(Context context, String packageName) {
        if (packageName == null) return false;
        try {
            return context.getPackageManager().getApplicationInfo(packageName, 0).enabled;
        } catch (Exception ignored) {
            return false;
        }
    }

    public Brand brand() {
        return brand;
    }

    public String label() {
        return brand.label;
    }

    /** Package that hosts the CarLife mobile-device side, or null when nothing compatible is installed. */
    public String packageName() {
        return launchPackage;
    }

    public int protocolMajor() {
        return brand.protocolMajor;
    }

    public int protocolMinor() {
        return brand.protocolMinor;
    }

    /** True when the phone keeps the media channels closed until it has seen the HU version. */
    public boolean deferredChannels() {
        return brand.deferredChannels;
    }

    /** True when the HU info payload must follow the official CarlifeDeviceInfo field numbers. */
    public boolean officialDeviceInfo() {
        return brand.officialDeviceInfo;
    }

    /** Intent that brings the car-link UI up, or null when this build cannot address it. */
    public Intent launchIntent(Context context) {
        if (launchPackage == null) return null;
        if (brand.activityName != null) {
            return new Intent()
                    .setComponent(new android.content.ComponentName(launchPackage, brand.activityName))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
        }
        Intent launch = context.getPackageManager().getLaunchIntentForPackage(launchPackage);
        return launch == null ? null : launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK);
    }

    /** Brings the car-link app up. Returns false when the ROM refuses the intent (MIUI background pop-up). */
    public boolean launch(Activity activity) {
        Intent intent = launchIntent(activity);
        if (intent == null) return false;
        try {
            activity.startActivity(intent);
            return true;
        } catch (Exception refused) {
            return false;
        }
    }

    /**
     * One-line-per-fact report for the diagnostics page: which component was chosen, its version,
     * whether the entry still resolves, and whether the Baidu CarLife side is present.
     */
    public String diagnose(Context context) {
        StringBuilder report = new StringBuilder("车联入口：").append(label());
        if (launchPackage == null) {
            return report.append(" · 未检测到兼容的车联组件（OPPO Car+ / 小米 CarWith）").toString();
        }
        report.append(" · ").append(launchPackage);
        try {
            PackageManager manager = context.getPackageManager();
            PackageInfo info = manager.getPackageInfo(launchPackage, 0);
            report.append(' ').append(info.versionName);
            long code = Build.VERSION.SDK_INT >= 28 ? info.getLongVersionCode() : info.versionCode;
            report.append("（").append(code).append("）");
            Intent intent = launchIntent(context);
            if (intent != null) {
                boolean resolvable = manager.resolveActivity(intent, 0) != null;
                report.append(resolvable ? " · 入口可用" : " · 入口不可用（Activity 未导出或已改名）");
            }
        } catch (Exception missing) {
            report.append(" · 未安装");
        }
        if (installed(context, "com.baidu.carlife.xiaomi")) report.append(" · 含小米 CarLife 组件");
        report.append(" · CarLife ").append(protocolMajor()).append('.').append(protocolMinor());
        return report.toString();
    }
}
