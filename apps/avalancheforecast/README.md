# Avalanche Forecast

This app uses the National Avalanche Center's documented public API, filtered
to the Gallatin National Forest Avalanche Center (GNFAC) forecast zones. During
setup, choose one of the eight GNFAC zones from the list. The default **Test
mode** shows all five danger levels and a missing-validity example for two
seconds each, plus brief unavailable-data and off-season/no-report examples.
Test screens use the live forecast layout and scrolling behavior with sample data. Select a zone
to show its live forecast. The **Display title** setting changes the heading at
the top of the screen. Each text row scrolls independently only when it is
wider than the display.

When an official avalanche warning is active, the compact display shows a red
**CHECK FORECAST** prompt so it fits on the 64×32 panel.
When the danger rating is **HIGH** or **EXTREME**, the rating appears in black
on a full-width red band.

The API supplies each zone's current danger level, validity dates, danger color,
warning metadata, and general travel advice. It does not supply the full zone
forecast's avalanche problems, aspects, likelihood, size, elevation breakdown,
weather discussion, or forecaster discussion. Those details remain on the
official [GNFAC forecast page](https://www.mtavalanche.com/avalanche-forecast).

The display is a quick status summary, not a trip-planning tool. Read the full
current forecast and make your own terrain and weather assessment before
entering backcountry terrain. Forecasts apply to the forecast zone and stated
validity period, not to every slope or route.

Data source: [Avalanche.org Public API](https://github.com/NationalAvalancheCenter/Avalanche.org-Public-API-Docs).

The display prioritizes the issue time, expiration, danger rating, and warning
status. The API's travel advice is general advice for the danger rating rather
than zone-specific guidance, so it is not shown on the compact display.

For local troubleshooting, enable the **Debug logging** configuration toggle
or render with `debug=true`. Pixlet logs the request URL and selected zone,
response status/content type/body length, a short response prefix, returned
zone IDs/names, and the selected zone's danger/expiry fields.
