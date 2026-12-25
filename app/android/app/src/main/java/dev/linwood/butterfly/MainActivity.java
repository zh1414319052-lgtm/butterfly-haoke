package dev.linwood.butterfly;

import android.Manifest;
import android.content.ContentResolver;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.media.MediaPlayer;
import android.media.MediaRecorder;
import android.net.Uri;
import android.os.Build;
import android.os.SystemClock;
import android.view.KeyEvent;
import android.view.View;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.core.app.ActivityCompat;
import androidx.core.content.ContextCompat;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.util.HashMap;
import java.util.Map;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;


public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "linwood.dev/butterfly";
    private static final int REQUEST_CODE_RECORD_AUDIO = 9401;
    private Map<String, Object> importIntent;

    private MediaRecorder voiceRecorder;
    private File currentRecordingFile;
    private long recordingStartMs = 0L;
    private MethodChannel.Result pendingRecordPermissionResult;

    private MediaPlayer voicePlayer;
    private boolean voicePlayerPrepared = false;

    @Override
    public boolean dispatchKeyEvent(@NonNull KeyEvent event) {
        // Function keys can arrive in touch mode with no focused Android view.
        if (getCurrentFocus() == null) {
            View flutterView = findViewById(FLUTTER_VIEW_ID);
            if (flutterView != null) {
                flutterView.requestFocus();
            }
        }
        return super.dispatchKeyEvent(event);
    }

    @Override
    @Nullable
    public String getInitialRoute() {
        if (handleIntent(getIntent())) {
            return "/intent";
        }
        return super.getInitialRoute();
    }

    @Override
    protected void onNewIntent(@NonNull Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        if (handleIntent(intent) && getFlutterEngine() != null) {
            getFlutterEngine().getNavigationChannel().pushRoute("/intent");
        }
    }

    private boolean handleIntent(Intent intent) {
        String action = intent.getAction();
        String type = intent.getType();

        if (!Intent.ACTION_VIEW.equals(action)
                && !Intent.ACTION_EDIT.equals(action)
                && !Intent.ACTION_SEND.equals(action)) {
            return false;
        }
        Uri uri = intent.getData();
        if (uri == null) {
            uri = getParcelableExtraStream(intent);
        }
        if (uri == null && intent.getClipData() != null && intent.getClipData().getItemCount() > 0) {
            uri = intent.getClipData().getItemAt(0).getUri();
        }
        if (uri != null) {
            String scheme = uri.getScheme();
            if (!ContentResolver.SCHEME_CONTENT.equals(scheme)
                    && !ContentResolver.SCHEME_FILE.equals(scheme)
                    && !ContentResolver.SCHEME_ANDROID_RESOURCE.equals(scheme)) {
                return false;
            }
            if (type == null) {
                type = getContentResolver().getType(uri);
            }
            setImportIntent(type != null ? type : "application/octet-stream", uri.toString());
            return true;
        }
        if (Intent.ACTION_SEND.equals(action)) {
            String text = intent.getStringExtra(Intent.EXTRA_TEXT);
            if (text != null) {
                setImportIntent(type != null ? type : "text/plain", text.getBytes(StandardCharsets.UTF_8));
                return true;
            }
        }
        return false;
    }

    private void setImportIntent(String type, Object source) {
        Map<String, Object> payload = new HashMap<>();
        payload.put("type", type);
        payload.put("source", source);
        importIntent = payload;
    }

    @Nullable
    @SuppressWarnings("deprecation")
    private Uri getParcelableExtraStream(Intent intent) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            return intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri.class);
        }
        return intent.getParcelableExtra(Intent.EXTRA_STREAM);
    }

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    switch (call.method) {
                        case "getImportIntent":
                            result.success(importIntent);
                            break;
                        case "startVoiceRecording":
                            handleStartVoiceRecording(result);
                            break;
                        case "stopVoiceRecording":
                            handleStopVoiceRecording(result);
                            break;
                        case "cancelVoiceRecording":
                            releaseRecorder(true);
                            result.success(true);
                            break;
                        case "playVoiceNote":
                            String path = call.argument("path");
                            handlePlayVoiceNote(path, result);
                            break;
                        case "pauseVoiceNote":
                            handlePauseVoiceNote(result);
                            break;
                        case "resumeVoiceNote":
                            handleResumeVoiceNote(result);
                            break;
                        case "stopVoiceNote":
                            releasePlayer();
                            result.success(true);
                            break;
                        case "getVoicePlaybackState":
                            handleGetVoicePlaybackState(result);
                            break;
                        case "getHaokeUpdateIdentity":
                            try {
                                result.success(HaokeUpdateNativeBridge.readIdentity(this));
                            } catch (Exception e) {
                                result.error("UPDATE_IDENTITY_ERROR", e.getMessage(), null);
                            }
                            break;
                        default:
                            result.notImplemented();
                            break;
                    }
                });
    }

    private void handleStartVoiceRecording(@NonNull MethodChannel.Result result) {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO)
                != PackageManager.PERMISSION_GRANTED) {
            if (pendingRecordPermissionResult != null) {
                pendingRecordPermissionResult.error("BUSY", "Permission request in progress", null);
            }
            pendingRecordPermissionResult = result;
            ActivityCompat.requestPermissions(
                    this,
                    new String[]{Manifest.permission.RECORD_AUDIO},
                    REQUEST_CODE_RECORD_AUDIO
            );
            return;
        }
        startRecorderNow(result);
    }

    @Override
    public void onRequestPermissionsResult(
            int requestCode,
            @NonNull String[] permissions,
            @NonNull int[] grantResults
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQUEST_CODE_RECORD_AUDIO && pendingRecordPermissionResult != null) {
            MethodChannel.Result result = pendingRecordPermissionResult;
            pendingRecordPermissionResult = null;
            if (grantResults.length > 0 && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                startRecorderNow(result);
            } else {
                result.error("PERMISSION_DENIED", "Microphone permission denied", null);
            }
        }
    }

    @SuppressWarnings("deprecation")
    private void startRecorderNow(@NonNull MethodChannel.Result result) {
        releasePlayer();
        releaseRecorder(true);
        try {
            File outFile = new File(
                    getCacheDir(),
                    "butterfly_voice_" + System.currentTimeMillis() + ".m4a"
            );
            MediaRecorder recorder = Build.VERSION.SDK_INT >= Build.VERSION_CODES.S
                    ? new MediaRecorder(this)
                    : new MediaRecorder();
            recorder.setAudioSource(MediaRecorder.AudioSource.MIC);
            recorder.setOutputFormat(MediaRecorder.OutputFormat.MPEG_4);
            recorder.setAudioEncoder(MediaRecorder.AudioEncoder.AAC);
            recorder.setAudioSamplingRate(44100);
            recorder.setAudioEncodingBitRate(96000);
            recorder.setOutputFile(outFile.getAbsolutePath());
            recorder.prepare();
            recorder.start();
            voiceRecorder = recorder;
            currentRecordingFile = outFile;
            recordingStartMs = SystemClock.elapsedRealtime();
            result.success(true);
        } catch (Exception e) {
            releaseRecorder(true);
            result.error("RECORD_FAILED", e.getMessage(), null);
        }
    }

    private void handleStopVoiceRecording(@NonNull MethodChannel.Result result) {
        if (voiceRecorder == null || currentRecordingFile == null) {
            result.error("NOT_RECORDING", "No active voice recording", null);
            return;
        }
        File outFile = currentRecordingFile;
        long durationMs = Math.max(0L, SystemClock.elapsedRealtime() - recordingStartMs);
        try {
            voiceRecorder.stop();
        } catch (Exception e) {
            releaseRecorder(true);
            result.error("STOP_FAILED", e.getMessage(), null);
            return;
        }
        releaseRecorder(false);
        Map<String, Object> payload = new HashMap<>();
        payload.put("path", outFile.getAbsolutePath());
        payload.put("durationMs", (int) Math.min(Integer.MAX_VALUE, durationMs));
        result.success(payload);
    }

    private void releaseRecorder(boolean deleteFile) {
        if (voiceRecorder != null) {
            try {
                voiceRecorder.reset();
            } catch (Exception ignored) {
            }
            try {
                voiceRecorder.release();
            } catch (Exception ignored) {
            }
            voiceRecorder = null;
        }
        if (deleteFile && currentRecordingFile != null) {
            try {
                //noinspection ResultOfMethodCallIgnored
                currentRecordingFile.delete();
            } catch (Exception ignored) {
            }
        }
        currentRecordingFile = null;
        recordingStartMs = 0L;
    }

    private void handlePlayVoiceNote(@Nullable String path, @NonNull MethodChannel.Result result) {
        if (path == null || path.isEmpty()) {
            result.error("INVALID_PATH", "Audio path is empty", null);
            return;
        }
        releasePlayer();
        try {
            MediaPlayer player = new MediaPlayer();
            player.setDataSource(path);
            player.prepare();
            player.setOnCompletionListener(mp -> releasePlayer());
            player.start();
            voicePlayer = player;
            voicePlayerPrepared = true;
            Map<String, Object> payload = new HashMap<>();
            payload.put("durationMs", Math.max(0, player.getDuration()));
            result.success(payload);
        } catch (Exception e) {
            releasePlayer();
            result.error("PLAY_FAILED", e.getMessage(), null);
        }
    }

    private void handlePauseVoiceNote(@NonNull MethodChannel.Result result) {
        if (voicePlayer != null && voicePlayerPrepared) {
            try {
                if (voicePlayer.isPlaying()) {
                    voicePlayer.pause();
                }
            } catch (Exception ignored) {
            }
        }
        result.success(true);
    }

    private void handleResumeVoiceNote(@NonNull MethodChannel.Result result) {
        if (voicePlayer != null && voicePlayerPrepared) {
            try {
                if (!voicePlayer.isPlaying()) {
                    voicePlayer.start();
                }
            } catch (Exception ignored) {
            }
        }
        result.success(true);
    }

    private void handleGetVoicePlaybackState(@NonNull MethodChannel.Result result) {
        Map<String, Object> payload = new HashMap<>();
        if (voicePlayer != null && voicePlayerPrepared) {
            try {
                payload.put("playing", voicePlayer.isPlaying());
                payload.put("positionMs", Math.max(0, voicePlayer.getCurrentPosition()));
                payload.put("durationMs", Math.max(0, voicePlayer.getDuration()));
                result.success(payload);
                return;
            } catch (Exception ignored) {
            }
        }
        payload.put("playing", false);
        payload.put("positionMs", 0);
        payload.put("durationMs", 0);
        result.success(payload);
    }

    private void releasePlayer() {
        voicePlayerPrepared = false;
        if (voicePlayer != null) {
            try {
                if (voicePlayer.isPlaying()) {
                    voicePlayer.stop();
                }
            } catch (Exception ignored) {
            }
            try {
                voicePlayer.release();
            } catch (Exception ignored) {
            }
            voicePlayer = null;
        }
    }

    @Override
    protected void onDestroy() {
        releaseRecorder(true);
        releasePlayer();
        super.onDestroy();
    }
}
