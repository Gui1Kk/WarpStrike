# CS2 profile

`FrameWarp.ini` holds the few FrameWarp settings WarpStrike changes for CS2 tests. Everything else stays at FrameWarp's defaults until the baseline test says otherwise.

As results come in, each change goes here with a one-line reason and the test that justified it.

| Setting | Value | Why |
|---|---|---|
| `FpsCounter` | 1 | See game fps vs. output refresh while testing |
| `LatencyCounter` | 1 | FrameWarp's own estimate of latency added or removed |
| `RecordDiagnostics` | 1 | Logs and frame captures for depth and HUD work. Set it to 0 for every performance run (see docs/PERFORMANCE.md): it turns on timing and logging |
| `ForceBorderless` | 0 | CS2 has a fullscreen windowed mode |
