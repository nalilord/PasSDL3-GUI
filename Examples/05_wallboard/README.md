# Wallboard

[![Network traffic, encoder health, logical CPU meters, latency, availability and power](../../Docs/images/wallboard-overview.png)](../../Docs/images/wallboard-overview.png)

This native PSG example uses the Xenome wallboard layout. All readings,
host names and outages are simulated. The program opens no network connections
and needs no browser, HTML file or external images.

## Run it

From the repository root, follow the [SDL setup](../../README.md#quick-start)
and use the command for your platform.

```sh
bash build-wsl-generic.sh Examples/05_wallboard/Wallboard.dpr Win64
./Bin/Win64/Wallboard.exe
```

```sh
bash build-wsl-generic.sh Examples/05_wallboard/Wallboard.dpr Linux64
./Bin/Linux64/Wallboard
```

The example opens at 1280 × 720 and scales to desktop displays. Its minimum
window is 1152 × 680. The Windows preview uses locally installed Barlow
Condensed, Segoe UI and Consolas. PSG falls back to the platform fonts when needed.

- **Update interval** sets how often new data arrives. Choose 1, 2, 3, 5
  or 10 seconds. The default is 5 seconds. The charts always show the last
  five minutes. Changing the interval starts a fresh countdown to the next
  update and keeps both the history and page rotation clock intact.
- **Area fill** changes the shading under the traces. Try **Off** for lines
  alone, **Soft** for lighter shading or **Strong** for more contrast.
  **Normal** restores the original opacity. Both selectors apply to both pages.
- **Smooth** draws each trace right up to **Now**. Bars enter from the
  right at their recorded height. The update interval controls when the
  numeric readings, gauges and meters refresh. They ease into new values
  over 480 ms, except for the dropped-frame count, which updates immediately.
  Click **Smooth** to switch to **Instant** for stationary snapshots.
- Use **Hints on** or **Hints off** to toggle data inspection. Hover over a
  chart for the sample age and actual readings, a meter for its CPU and
  segment range, or a ring for its reading and the scale at the pointer.
  The two switches are independent and apply to both pages.
- Select **Stream active** to hide the encoder charts and expand the rest of the overview.
- Select **Systems** to see nine hosts. The inner ring and solid trace show
  CPU use. The outer ring and dashed trace show RAM use. The thermometer
  and four bars show the current temperature band. Hatching marks missing
  samples. Select a tile for its history, per-core meters and machine details.
  Try SVR2 for 72 cores or SVR3 for a stale host. Close with **Esc**.
- The countdown switches pages every minute. Click it to pause or resume.
  A host detail suspends rotation while it is open. **F11** toggles fullscreen.

[![Server cards with paired CPU and memory gauges and a stale server](../../Docs/images/wallboard-systems.png)](../../Docs/images/wallboard-systems.png)

[Inspecting CPU segments](../../Docs/images/wallboard-meter-hint.png) ·
[Inspecting host history](../../Docs/images/wallboard-host-hint.png)

## Supply your own samples

[Wallboard.Data.pas](Wallboard.Data.pas) supplies one reading per second
for the line plots and one count per completed three-second interval for
dropped frames. In Smooth mode the simulator generates enough readings
to cover the next refresh. PSG draws only the part that has elapsed.
A refresh continues the same trace, including any bar in progress.
The dropped-frame total counts completed buckets at the last refresh.

For a real source, replace the generator with samples from your collector.
Keep blocking I/O off the UI thread.

[Wallboard.dpr](Wallboard.dpr) reuses the control tree between samples.
`Trace` replaces a history in one call. For incremental updates, set a plot's
`History` to 301 for a five-minute line at one-second resolution. Call
`PushFrame` on the UI thread once per timestamp with one value per series.
Pass the current percentages to `TGuiMeterBank.SetValues`. The
[control guide](../../Docs/DEVELOPER_GUIDE.md#wallboard-controls) explains
how to reuse the theme, thresholds and plots independently.

## Plot multiple sources

Each network interface plots RX and TX together. Each series has a name,
a base color and its own style. This example uses separate histories for
receive and send on a common scale.

```pascal
Plot.SetRange(0, 25);
Plot.SampleIntervalSeconds:=1;
Plot.ValueSuffix:=' Mbit/s';
Plot.ShowDataHints:=True;
Plot.AddSeries('RX', RGB($43CEE8));
Plot.AddSeries('TX', RGB($9392F3));
Plot.SetSeriesStyle(0, 78, False, 1.0);
Plot.SetSeriesStyle(1, 46, True, 1.0);
Plot.SetSamples(ReceiveHistory, 0);
Plot.SetSamples(SendHistory, 1);
```

The arguments to `SetSeriesStyle` are series index, fill opacity (0–255),
dashed line and line width. A zero opacity hides the fill. Each fill uses
the series color and fades linearly to transparent at the plot bottom.
Use `SetSeriesBands` to change the stroke color at value thresholds. The
plot's `SampleIntervalSeconds` describes the spacing of the data.

For smooth playback, append the next five one-second readings to each
series and call `Plot.SetTimeWindow(300, ElapsedMs, 5)` before each paint.
Measure elapsed time from the sample immediately before those five.
The simulator can generate those readings ahead of time. A live collector
can play a received batch over its duration at the cost of one batch of
latency. For direct timestamps, omit the third argument and pass the age
of the newest reading in milliseconds.

## Automated checks

Run with `-self-test` to exercise the motion and hint switches, hover targets,
interval selector, area fill, stream switch, navigation, rotation and host
inspection through PSG. Add `-capture-dir=PATH` to save the views and
tooltip captures at 1920 × 957, or include `-compact` for 1280 × 720.
For a headless run, set
`SDL_VIDEODRIVER=dummy` in the executable's environment.
