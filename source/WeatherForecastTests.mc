import Toybox.Lang;
import Toybox.Test;
import Toybox.Application;
import Toybox.Graphics;
import Toybox.System;
import Toybox.Time;

(:test)
function hazardFamilies(logger as Test.Logger) as Boolean {
    var standard = [0, 1, 2, 9, 20, 22, 23, 29, 39, 40, 52];
    for (var i = 0; i < standard.size(); i++) { Test.assertEqual(weatherHazardFamily(standard[i]), 0); }
    var hazards = [3, 4, 5, 6, 7, 8, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 21, 24, 25, 26, 27, 28, 30, 31, 32, 33, 34, 35, 36, 37, 38, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51];
    for (var j = 0; j < hazards.size(); j++) { Test.assert(weatherHazardFamily(hazards[j]) > 0); }
    Test.assertEqual(weatherHazardFamily(null), -1);
    Test.assertEqual(weatherHazardFamily(53), -1);
    Test.assertEqual(weatherHazardFamily(99), -1);
    Test.assertEqual(weatherProviderWmoToGarminCondition(97), 6);
    return true;
}

(:test)
function hazardWindowsBridgeOneHour(logger as Test.Logger) as Boolean {
    var windows = weatherBuildHazardWindows([[0, 14], [3600, 3], [7200, 0], [10800, 15], [14400, 6], [18000, 12]], 0, null);
    Test.assertEqual(windows.size(), 6);
    Test.assertEqual(windows[0], 3);
    Test.assertEqual(windows[1], 0);
    Test.assertEqual(windows[2], 14400);
    Test.assertEqual(windows[3], 6);
    Test.assertEqual(windows[4], 14400);
    Test.assertEqual(windows[5], 21600);
    Test.assertEqual(weatherBuildHazardWindows([[0, 3], [3600, 0], [7200, 20], [10800, 3]], 0, null).size(), 6);
    return true;
}

(:test)
function hazardWindowsRespectMissingData(logger as Test.Logger) as Boolean {
    Test.assertEqual(weatherBuildHazardWindows([[0, 3], [3600, null], [7200, 3]], 0, null).size(), 6);
    Test.assertEqual(weatherBuildHazardWindows([[0, 3], [3600, 53], [7200, 3]], 0, null).size(), 6);
    Test.assertEqual(weatherBuildHazardWindows([[0, 3], [null, 0], [7200, 3]], 0, null).size(), 6);
    Test.assertEqual(weatherBuildHazardWindows([[0, 3], [7200, 3]], 0, null).size(), 6);
    var current = weatherBuildHazardWindows([[0, 3], [3600, 3], [7200, 3]], 5400, null);
    Test.assertEqual(current[1], 3600);
    Test.assertEqual(current[2], 10800);
    Test.assertEqual(weatherBuildHazardWindows([[0, 0], [3600, 20]], 0, null).size(), 0);
    Test.assertEqual(weatherBuildHazardWindows([], 0, null).size(), 0);
    var packed = weatherBuildHazardWindows([3, null, 3, 0, 20, 3], 3600, 3600);
    Test.assertEqual(packed.size(), 9);
    Test.assertEqual(packed[1], 3600);
    Test.assertEqual(packed[8], 25200);
    return true;
}

(:test)
function hazardHoursAndColors(logger as Test.Logger) as Boolean {
    Test.assertEqual(weatherFormatHazardHours(22 * 3600, 27 * 3600, 0), "22-3H");
    Test.assertEqual(weatherFormatHazardHours(0, 3600, 19800), "5-6H");
    Test.assertEqual(weatherHazardDayColor(0, 0, 0), 0xFFFFFF);
    Test.assertEqual(weatherHazardDayColor(86400, 0, 0), 0xFFD6C4);
    Test.assertEqual(weatherHazardDayColor(172800, 0, 0), 0xFFB494);
    Test.assertEqual(weatherHazardDayColor(259200, 0, 0), 0xFF9161);
    Test.assertEqual(weatherHazardDayColor(86400, 86400, 0), 0xFFFFFF);
    Test.assertEqual(weatherHazardDayColor(22 * 3600, 21 * 3600, 7200), 0xFFD6C4);
    Test.assertEqual(weatherHazardDayColor(86400, 0, -18000), 0xFFD6C4);
    return true;
}

(:test)
class HazardForecastTestView extends Segment34View {
    function initialize() {
        Segment34View.initialize();
    }

    function checkDefaultWeatherRows() as Void {
        var metrics = getWind() + " " + getDailyFeelsLike() + " " + getUVIndex() + " " + getHumidity();
        Test.assertEqual(cachedValues[:dataAboveLine1] as String, metrics);
        Test.assert(cachedValues.hasKey(:lowerWeatherLayout));
    }

    function checkPacking(dc as Graphics.Dc) as Void {
        var rain = Application.loadResource(Rez.Strings.WEATHER_3) as String;
        var storm = Application.loadResource(Rez.Strings.WEATHER_STORM) as String;
        var friday = Application.loadResource(Rez.Strings.DAY_OF_WEEK_FRI) as String;
        var saturday = Application.loadResource(Rez.Strings.DAY_OF_WEEK_SAT) as String;
        var sunday = Application.loadResource(Rez.Strings.DAY_OF_WEEK_SUN) as String;
        var windows = [3, 3600, 7200, 3, 14400, 25200, 3, 28800, 32400,
            3, 72000, 75600, 3, 79200, 82800, 6, 93600, 97200, 3, 104400, 108000,
            3, 60 * 3600, 64 * 3600, 3, 84 * 3600, 88 * 3600];
        var pair = rain + " 3-4H 6-9H";
        var pairWidth = dc.getTextWidthInPixels(pair, fontSmallData);
        var narrow = buildHazardForecastPages(dc, pairWidth - 1, 0, 7200, windows);
        Test.assertEqual(narrow[1], WEATHER_HAZARD_WINDOW_WIDTH);
        var medium = buildHazardForecastPages(dc, pairWidth, 0, 7200, windows);
        Test.assertEqual(medium[1], 2 * WEATHER_HAZARD_WINDOW_WIDTH);

        var wide = buildHazardForecastPages(dc, 600, 0, 7200, windows);
        var expected = [pair + " 10-11H", rain + " 22-23H", friday + ": " + rain + " 0-1H",
            friday + ": " + storm + " 4-5H", friday + ": " + rain + " 7-8H",
            saturday + ": " + rain + " 14-18H", sunday + ": " + rain + " 14-18H"];
        Test.assertEqual(wide.size(), expected.size() + 1);
        for (var i = 0; i < expected.size(); i++) {
            Test.assertEqual(formatHazardForecastPage(windows, wide[i], wide[i + 1], 0, 7200, null), expected[i]);
        }
        var overnight = [3, 20 * 3600, 25 * 3600];
        Test.assertEqual(formatHazardForecastPage(overnight, 0, 3, 23 * 3600, 7200, null), rain + " 22-3H");
    }

    function checkFitting(dc as Graphics.Dc) as Void {
        var friday = Application.loadResource(Rez.Strings.DAY_OF_WEEK_FRI) as String;
        var ash = Application.loadResource(Rez.Strings.WEATHER_38) as String;
        var shortAsh = Application.loadResource(Rez.Strings.HAZARD_SHORT_VOLCANIC_ASH) as String;
        var full = friday + ": " + ash + " 14-18H";
        var short = friday + ": " + shortAsh + " 14-18H";
        var windows = [38, 36 * 3600, 40 * 3600, 38, 44 * 3600, 46 * 3600];

        var fonts = smallDataHeight > 13 ? [fontSmallData, fontBattery, getCompactFont()] : [fontSmallData, getCompactFont()];
        for (var i = 0; i < fonts.size(); i++) {
            var font = fonts[i];
            var fullWidth = dc.getTextWidthInPixels(full, font);
            var fullFit = fitHazardForecastPage(dc, fullWidth, windows, 0, WEATHER_HAZARD_WINDOW_WIDTH, 0, 7200);
            Test.assertEqual(fullFit[1], full);
            Test.assertEqual(dc.getTextWidthInPixels(full, fullFit[0]), fullWidth);

            var shortWidth = dc.getTextWidthInPixels(short, font);
            var shortFit = fitHazardForecastPage(dc, shortWidth, windows, 0, WEATHER_HAZARD_WINDOW_WIDTH, 0, 7200);
            Test.assertEqual(shortFit[1], short);
            Test.assertEqual(dc.getTextWidthInPixels(short, shortFit[0]), shortWidth);
        }

        var pair = short + " 22-0H";
        var pairWidth = dc.getTextWidthInPixels(pair, fontSmallData);
        Test.assertEqual(buildHazardForecastPages(dc, pairWidth - 1, 0, 7200, windows)[1], WEATHER_HAZARD_WINDOW_WIDTH);
        Test.assertEqual(buildHazardForecastPages(dc, pairWidth, 0, 7200, windows)[1], windows.size());
        Test.assertEqual(fitHazardForecastPage(dc, pairWidth, windows, 0, windows.size(), 0, 7200)[1], pair);
    }
}

(:test)
function hazardForecastFitsCompleteIntervals(logger as Test.Logger) as Boolean {
    var options = {:width => 64, :height => 24};
    var bitmap = Graphics has :createBufferedBitmap ? Graphics.createBufferedBitmap(options).get()
        : new Graphics.BufferedBitmap(options);
    var view = new HazardForecastTestView();
    view.checkPacking(bitmap.getDc());
    view.checkFitting(bitmap.getDc());
    return true;
}

(:test)
function dailyFeelsLikeRange(logger as Test.Logger) as Boolean {
    Test.assertEqual(weatherFormatDailyFeelsLike([7.4f, 16.6f, 0], 3600, 0, "C"), "\uE0007-17\u00B0");
    Test.assertEqual(weatherFormatDailyFeelsLike([0.0f, 10.0f, 0], 3600, 0, "F"), "\uE00032-50\u00B0");
    Test.assertEqual(weatherFormatDailyFeelsLike([-7.6f, -1.6f, 0], 3600, 0, "C"), "\uE000-8--2\u00B0");
    Test.assertEqual(weatherFormatDailyFeelsLike([0.0f, 10.0f, 0], 86400, 0, "C"), "");
    Test.assertEqual(weatherFormatDailyFeelsLike([0.0f, 10.0f, 86400], 22 * 3600, 7200, "C"), "\uE0000-10\u00B0");
    Test.assertEqual(weatherFormatDailyFeelsLike([null, 10.0f, 0], 0, 0, "C"), "");
    Test.assertEqual(weatherFormatDailyFeelsLike([10.0f, 0.0f, 0], 0, 0, "C"), "");
    Test.assertEqual(weatherFormatDailyFeelsLike(null, 0, 0, "C"), "");
    return true;
}

(:test)
function weatherMemoryAndCompatibility(logger as Test.Logger) as Boolean {
    Test.assertEqual(weatherProviderForecastLimitForMemory(32768, false), 36);
    Test.assertEqual(weatherProviderForecastLimitForMemory(65536, true), 36);
    Test.assertEqual(weatherProviderForecastLimitForMemory(65536, false), 72);
    var legacy = weatherProviderDecodeBackgroundCurrentEntry([3, 12, 10.0f, 80, 50, 180, 2.0f, 15, 8, 1.0f]);
    Test.assert(legacy.get("dailyFeelsLike") == null);
    var decoded = weatherProviderDecodeBackgroundCurrentEntry([3, 12, 10.0f, 80, 50, 180, 2.0f, 15, 8, 1.0f, [2.0f, 14.0f, 0]]);
    Test.assertEqual((decoded.get("dailyFeelsLike") as Array)[1], 14.0f);
    var columns = [0, 12, 8, [3, 3, 0, 0, 6, 6, 6, 6, 4, 4, 4, 4], [], [1, 2, 3, 4, 5, 6, 7, 8], [], [], [], [], []];
    var limited = weatherProviderLimitHourlyColumns(columns, 4);
    Test.assertEqual(limited[1], 4);
    Test.assertEqual(limited[2], 4);
    Test.assertEqual((limited[3] as Array).size(), 4);
    Test.assertEqual((limited[5] as Array).size(), 4);
    Test.assertEqual(columns[1], 12);
    Test.assertEqual(weatherProviderLimitHourlyColumns(columns, 0).size(), 0);
    return true;
}

(:test)
function weatherCompactColumns(logger as Test.Logger) as Boolean {
    var hourly = {"weather_code" => [61, 63, 0, 65], "temperature_2m" => [1.0f, 2.0f, 3.0f, 4.0f]};
    var columns = weatherProviderBuildHourlyColumns(hourly, [0, 3600, 7200, 10800], 0, 72);
    Test.assertEqual(columns[1], 4);
    Test.assertEqual(columns[2], 0);
    Test.assertEqual((columns[4] as Array).size(), 0);
    Test.assertEqual((columns[3] as Array)[0], 14);
    Test.assertEqual(columns.size(), 5);
    var compact = weatherProviderBuildHourlyColumns(hourly, [0, 3600, 7200, 10800], 0, 36);
    Test.assertEqual(compact[1], 4);
    Test.assertEqual(compact[2], 0);
    Test.assertEqual((compact[3] as Array)[3], (columns[3] as Array)[3]);
    Test.assertEqual(compact.size(), 5);
    var gap = weatherProviderBuildHourlyColumns(hourly, [0, 3600, 10800, 14400], 0, 72);
    Test.assert((gap[3] as Array)[2] == null);
    Test.assertEqual((gap[3] as Array)[3], 0);
    Test.assertEqual((gap[3] as Array)[4], 15);
    var params = weatherProviderBuildOpenMeteoParams([48.0f, 2.0f]);
    Test.assertEqual(params.get("hourly"), "weather_code,precipitation_probability,uv_index");
    return true;
}

(:test)
function weatherSnapshotDailyRangeAndFallback(logger as Test.Logger) as Boolean {
    var now = 22 * 3600 + 1800;
    var data = {
        "utc_offset_seconds" => 7200,
        "timezone" => "Europe/Paris",
        "current" => {"time" => now, "weather_code" => 61, "apparent_temperature" => 20.0f},
        "hourly" => {"time" => [22 * 3600, 23 * 3600, 24 * 3600], "weather_code" => [61, 63, 95],
            "uv_index" => [1.0f, 2.0f, 3.0f], "precipitation_probability" => [70, 80, 90]},
        "daily" => {
            "time" => [-7200, 79200, 165600],
            "apparent_temperature_min" => [-5.0f, -1.0f, 2.0f],
            "apparent_temperature_max" => [10.0f, 8.0f, 14.0f]
        }
    };
    var encoded = weatherProviderBuildEncodedOpenMeteoSnapshot(data, [48.0f, 2.0f], now) as Dictionary;
    var snapshot = weatherProviderDecodeBackgroundSnapshot(encoded) as Dictionary;
    var current = snapshot.get("current") as Dictionary;
    Test.assertEqual(current.get("uvIndex"), 1.0f);
    Test.assertEqual(current.get("precipitationChance"), 70);
    var range = current.get("dailyFeelsLike") as Array;
    Test.assertEqual(range[0], -1.0f);
    Test.assertEqual(range[1], 8.0f);
    Test.assertEqual(range[2], 86400);
    Test.assertEqual(weatherFormatDailyFeelsLike(range, now, 7200, "C"), "\uE000-1-8\u00B0");
    var columns = snapshot.get("hourlyColumns") as Array;
    Test.assertEqual(columns[0], 22 * 3600);
    Test.assertEqual(columns[1], 3);
    encoded["q"] = weatherProviderLimitHourlyColumns(columns, 1);
    var decoded = weatherProviderDecodeBackgroundSnapshot(encoded) as Dictionary;
    Test.assertEqual((decoded.get("hourlyColumns") as Array)[1], 1);
    Test.assertEqual(((decoded.get("current") as Dictionary).get("dailyFeelsLike") as Array)[1], 8.0f);
    encoded["q"] = [];
    var currentOnly = weatherProviderDecodeBackgroundSnapshot(encoded) as Dictionary;
    Test.assertEqual((currentOnly.get("hourly") as Array).size(), 0);
    Test.assertEqual(((currentOnly.get("current") as Dictionary).get("dailyFeelsLike") as Array)[0], -1.0f);
    var invalidHourly = data.get("hourly") as Dictionary;
    invalidHourly["time"] = "invalid";
    Test.assert(weatherProviderBuildEncodedOpenMeteoSnapshot(data, [48.0f, 2.0f], now) == null);
    return true;
}

(:test)
function weatherBackgroundKeepsLastGoodSnapshot(logger as Test.Logger) as Boolean {
    var savedSnapshot = Application.Storage.getValue(WEATHER_SNAPSHOT_KEY);
    var savedState = Application.Storage.getValue(WEATHER_PROVIDER_STATE_KEY);
    var now = Time.now().value();
    try {
        var snapshot = {
            "t" => now, "l" => [48.0f, 2.0f], "o" => 7200,
            "c" => [3], "q" => [now, 3, 0, [3, 3, 6], []]
        };
        var success = weatherProviderBuildBackgroundSuccessPayloadFromEncodedSnapshot(
            snapshot, now, now + 1, WEATHER_PROVIDER_LOCATION_SOURCE_DEVICE
        );
        Test.assert(weatherProviderApplyBackgroundPayload(success));
        Test.assertEqual(weatherProviderLoadOpenMeteoState().get("lastSuccessAt"), now + 1);
        Test.assertEqual(weatherProviderLoadSnapshot().get("fetchedAt"), now);

        var failure = weatherProviderBuildBackgroundFailurePayload(
            WEATHER_PROVIDER_BACKGROUND_RESULT_REQUEST_FAILED, now + 2, -403, WEATHER_PROVIDER_LOCATION_SOURCE_DEVICE
        );
        Test.assert(!weatherProviderApplyBackgroundPayload(failure));
        var state = weatherProviderLoadOpenMeteoState();
        Test.assertEqual(state.get("lastSuccessAt"), now + 1);
        Test.assertEqual(state.get("lastErrorCode"), -403);
        Test.assertEqual(weatherProviderLoadSnapshot().get("fetchedAt"), now);
    } finally {
        if (savedSnapshot == null) { weatherProviderDeleteSnapshot(); }
        else { Application.Storage.setValue(WEATHER_SNAPSHOT_KEY, savedSnapshot); }
        if (savedState == null) { weatherProviderDeleteState(); }
        else { Application.Storage.setValue(WEATHER_PROVIDER_STATE_KEY, savedState); }
    }
    return true;
}

(:test)
function weatherViewRendersForecast(logger as Test.Logger) as Boolean {
    var savedSnapshot = Application.Storage.getValue(WEATHER_SNAPSHOT_KEY);
    var savedProperties = {};
    var properties = {"weatherProvider" => 1, "weatherLine1Shows" => 78, "weatherLine2Shows" => 79, "tempUnit" => 2,
        "sunriseFieldShows" => -2, "sunsetFieldShows" => -2};
    var now = Time.now().value();
    try {
        var keys = properties.keys();
        for (var i = 0; i < keys.size(); i++) {
            savedProperties[keys[i]] = Application.Properties.getValue(keys[i] as String);
            Application.Properties.setValue(keys[i] as String, properties[keys[i]]);
        }
        weatherProviderStoreSnapshot({
            "version" => WEATHER_SNAPSHOT_VERSION, "provider" => WEATHER_PROVIDER_OPEN_METEO_NAME,
            "fetchedAt" => now, "location" => [48.0f, 2.0f], "utcOffsetSeconds" => 7200,
            "current" => {"condition" => 3, "windBearing" => 180, "windSpeed" => 12.0f,
                "uvIndex" => 12.0f, "relativeHumidity" => 100,
                "dailyFeelsLike" => [-40.0f, 40.0f, weatherProviderGetLocalDayStart(now, 7200)]},
            "hourlyColumns" => [now - now % 3600, 3, 0, [3, 3, 6], [], [], [], [], [], [], []]
        });
        var view = new HazardForecastTestView();
        var settings = System.getDeviceSettings();
        // A short native-color buffer fits older watch heaps and supports anti-aliased fonts.
        var options = {:width => settings.screenWidth, :height => 48};
        var bitmap = Graphics has :createBufferedBitmap ? Graphics.createBufferedBitmap(options).get()
            : new Graphics.BufferedBitmap(options);
        view.onShow();
        view.onUpdate(bitmap.getDc());
        view.onUpdate(bitmap.getDc());
        view.checkDefaultWeatherRows();
        view.onHide();
        logger.debug("Forecast rendered; free memory: " + System.getSystemStats().freeMemory);
    } finally {
        if (savedSnapshot == null) { weatherProviderDeleteSnapshot(); }
        else { Application.Storage.setValue(WEATHER_SNAPSHOT_KEY, savedSnapshot); }
        var savedKeys = savedProperties.keys();
        for (var j = 0; j < savedKeys.size(); j++) {
            Application.Properties.setValue(savedKeys[j] as String, savedProperties[savedKeys[j]]);
        }
    }
    return true;
}

(:test)
function weatherColdStartAndReinstall(logger as Test.Logger) as Boolean {
    var savedSnapshot = Application.Storage.getValue(WEATHER_SNAPSHOT_KEY);
    var settings = System.getDeviceSettings();
    var options = {:width => settings.screenWidth, :height => 48};
    var bitmap = Graphics has :createBufferedBitmap ? Graphics.createBufferedBitmap(options).get()
        : new Graphics.BufferedBitmap(options);
    try {
        for (var install = 0; install < 2; install++) {
            weatherProviderDeleteSnapshot();
            var view = new Segment34View();
            var dc = bitmap.getDc();
            view.onLayout(dc);
            view.onShow();
            view.onUpdate(dc);
            view.onUpdate(dc);
            view.onEnterSleep();
            view.onUpdate(dc);
            view.onExitSleep();
            view.onUpdate(dc);
            view.onHide();
        }
    } finally {
        if (savedSnapshot != null) {
            Application.Storage.setValue(WEATHER_SNAPSHOT_KEY, savedSnapshot);
        }
    }

    Test.assertEqual(weatherProviderGetPropertyOrDefault("missingTestProperty", 24), 24);
    Test.assert(weatherProviderNormalizeLocation([91.0f, 0.0f]) == null);
    Test.assert(weatherProviderNormalizeLocation([null, 0.0f]) == null);
    Test.assert(weatherProviderNormalizeLocation([90.0f, 180.0f]) != null);
    Test.assert(weatherProviderIsSnapshotFresh(100, 100));
    Test.assert(!weatherProviderIsSnapshotFresh(100, 99));
    Test.assert(!weatherProviderIsSnapshotFresh(100, 100 + WEATHER_PROVIDER_STALE_AFTER_S));
    return true;
}

(:test, :AMOLED)
function watchFaceOptionalGraphicsFollowSettings(logger as Test.Logger) as Boolean {
    var savedStyle = Application.Properties.getValue("aodStyle");
    var savedOutline = Application.Properties.getValue("clockOutlineStyle");
    try {
        Application.Properties.setValue("aodStyle", 0);
        Application.Properties.setValue("clockOutlineStyle", 0);
        var view = new Segment34View();
        var settings = System.getDeviceSettings();
        var options = {:width => settings.screenWidth, :height => 48};
        var bitmap = Graphics has :createBufferedBitmap ? Graphics.createBufferedBitmap(options).get()
            : new Graphics.BufferedBitmap(options);
        var dc = bitmap.getDc();
        view.onShow();
        view.onUpdate(dc);

        Application.Properties.setValue("aodStyle", 1);
        Application.Properties.setValue("clockOutlineStyle", 1);
        view.onSettingsChanged();
        view.onEnterSleep();
        view.onUpdate(dc);

        Application.Properties.setValue("aodStyle", 0);
        Application.Properties.setValue("clockOutlineStyle", 0);
        view.onSettingsChanged();
        view.onUpdate(dc);
        view.onExitSleep();
        view.onUpdate(dc);
        view.onHide();
    } finally {
        Application.Properties.setValue("aodStyle", savedStyle);
        Application.Properties.setValue("clockOutlineStyle", savedOutline);
    }
    return true;
}
