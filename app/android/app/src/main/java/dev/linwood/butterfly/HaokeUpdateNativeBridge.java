package dev.linwood.butterfly;

import android.content.Context;
import android.content.pm.PackageInfo;
import android.content.pm.PackageManager;
import android.content.pm.Signature;
import android.content.pm.SigningInfo;
import android.os.Build;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.core.content.pm.PackageInfoCompat;

import java.security.MessageDigest;
import java.util.Arrays;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

/**
 * Native runtime bridge for Haoke Android v1 signed client updates.
 * Supplies actual installed package identity, signing certificate SHA-256,
 * device ABI/SDK compatibility metadata, and verified public trust constants.
 */
public final class HaokeUpdateNativeBridge {
    public static final String SOFTWARE_ID = "7a318e019c7da837";
    public static final String UPDATE_API_PATH_PREFIX = "/api/client-updates/v1/";
    public static final String SIGNATURE_ALGORITHM = "Ed25519";
    public static final String PINNED_KEY_ID = "haoke-updates-000ef7a45a5a58d5";
    public static final String PINNED_PUBLIC_KEY =
            "+8cSV1C+t+6GipgPi3a2zjZ4T3W/Z+tZDKzzO4tQXOY=";

    private HaokeUpdateNativeBridge() {}

    @NonNull
    public static Map<String, Object> readIdentity(@NonNull Context context) throws Exception {
        PackageManager pm = context.getPackageManager();
        String packageName = context.getPackageName();
        PackageInfo info = getPackageInfoWithSigning(pm, packageName);
        long versionCode = PackageInfoCompat.getLongVersionCode(info);
        String versionName = info.versionName != null ? info.versionName : "";
        String certSha256 = extractSigningCertSha256(info);

        Map<String, Object> result = new HashMap<>();
        result.put("softwareId", SOFTWARE_ID);
        result.put("applicationId", packageName);
        result.put("versionCode", (int) Math.min(Integer.MAX_VALUE, versionCode));
        result.put("versionName", versionName);
        result.put("certificateSha256", certSha256 != null ? certSha256 : "");
        result.put("sdk", Build.VERSION.SDK_INT);
        result.put("abis", Arrays.asList(Build.SUPPORTED_ABIS));
        result.put("apiPathPrefix", UPDATE_API_PATH_PREFIX);
        result.put("algorithm", SIGNATURE_ALGORITHM);
        result.put("keyId", PINNED_KEY_ID);
        result.put("publicKey", PINNED_PUBLIC_KEY);
        return result;
    }

    @SuppressWarnings("deprecation")
    @NonNull
    private static PackageInfo getPackageInfoWithSigning(
            @NonNull PackageManager pm,
            @NonNull String packageName
    ) throws PackageManager.NameNotFoundException {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return pm.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(PackageManager.GET_SIGNING_CERTIFICATES)
            );
        } else if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            return pm.getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES);
        } else {
            return pm.getPackageInfo(packageName, PackageManager.GET_SIGNATURES);
        }
    }

    @SuppressWarnings("deprecation")
    @Nullable
    private static String extractSigningCertSha256(@NonNull PackageInfo info) throws Exception {
        Signature[] signatures = null;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            SigningInfo signingInfo = info.signingInfo;
            if (signingInfo != null) {
                signatures = signingInfo.hasMultipleSigners()
                        ? signingInfo.getApkContentsSigners()
                        : signingInfo.getSigningCertificateHistory();
            }
        }
        if (signatures == null || signatures.length == 0) {
            signatures = info.signatures;
        }
        if (signatures == null || signatures.length == 0) {
            return null;
        }
        MessageDigest digest = MessageDigest.getInstance("SHA-256");
        byte[] hash = digest.digest(signatures[0].toByteArray());
        StringBuilder sb = new StringBuilder(hash.length * 2);
        for (byte b : hash) {
            sb.append(String.format(Locale.US, "%02x", b & 0xff));
        }
        return sb.toString();
    }
}
