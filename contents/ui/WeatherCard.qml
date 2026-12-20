// NINE contributors modified this file on 2026-12-20. See SOURCES.md.
import QtQuick
import QtCore
import QtQuick.Layouts
import org.kde.plasma.components as PlasmaComponents
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as Plasma5Support
import org.kde.kirigami as Kirigami
import "WeatherService.js" as Weather

Rectangle {
    id: weatherCard

    readonly property bool weatherEnabled: Plasmoid.configuration.showWeather === true
    readonly property real latitude: Plasmoid.configuration.weatherLatitude
    readonly property real longitude: Plasmoid.configuration.weatherLongitude
    property string pendingRequest: ""
    property bool initialized: false
    visible: weatherEnabled
    implicitHeight: 60
    color: Kirigami.Theme.backgroundColor
    radius: 4
    border.color: Kirigami.Theme.textColor
    border.width: 1

    property string temperature: "—"
    property string condition: i18n("Loading weather…")
    property string weatherIcon: "weather-clouds"

    Timer {
        id: weatherUpdateTimer
        interval: 600000
        // Count from completion, so a timeout cannot race a periodic refresh.
        repeat: false
        onTriggered: {
            weatherCard.fetchWeatherFromAPI();
        }
    }

    Timer {
        id: initialFetch
        interval: 300
        onTriggered: weatherCard.fetchWeatherFromAPI()
    }

    Timer {
        id: requestDeadline
        interval: 11000
        onTriggered: {
            if (!weatherCard.pendingRequest) return;
            weatherCard.cancelRequest();
            if (weatherCard.weatherEnabled) weatherUpdateTimer.restart();
            weatherCard.temperature = "—";
            weatherCard.condition = i18n("Weather request timed out");
        }
    }

    function cancelRequest() {
        requestDeadline.stop();
        const request = pendingRequest;
        pendingRequest = "";
        if (request) transport.disconnectSource(request);
    }

    function refreshSettings() {
        if (!initialized) return;
        initialFetch.stop();
        weatherUpdateTimer.stop();
        cancelRequest();
        if (weatherEnabled) initialFetch.start();
    }

    onWeatherEnabledChanged: refreshSettings()
    onLatitudeChanged: refreshSettings()
    onLongitudeChanged: refreshSettings()
    Component.onDestruction: cancelRequest()

    RowLayout {
        anchors.fill: parent
        anchors.margins: 8
        spacing: 12

        Kirigami.Icon {
            source: weatherCard.weatherIcon
            implicitWidth: 40
            implicitHeight: 40
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            PlasmaComponents.Label {
                text: weatherCard.temperature
                font.pixelSize: 18
                font.bold: true
            }

            PlasmaComponents.Label {
                text: weatherCard.condition
                font.pixelSize: 12
                opacity: 0.7
            }
        }
    }

    function getWeatherIcon(code) {
        return Weather.getWeatherIcon(code);
    }

    function getWeatherDescription(code) {
        return i18n(Weather.getWeatherDescription(code));
    }


    function fetchWeatherFromAPI() {
        if (!initialized || !weatherEnabled || pendingRequest ||
                !Number.isFinite(latitude) || !Number.isFinite(longitude) ||
                Math.abs(latitude) > 90 || Math.abs(longitude) > 180) return;
        // A cancelled Qt XHR can replay a GET on transport failure. Use a single
        // bounded transfer. Only validated numeric values enter the fixed command.
        const url = "https://api.open-meteo.com/v1/forecast?latitude=" + Number(latitude)
            + "&longitude=" + Number(longitude) + "&current=temperature_2m,weather_code&timezone=auto";
        pendingRequest = "/usr/bin/curl --disable --silent --fail --retry 0 --max-time 10"
            + " --max-filesize 65536 --proto '=https' '" + url + "'";
        requestDeadline.start();
        transport.connectSource(pendingRequest);
    }

    Plasma5Support.DataSource {
        id: transport
        engine: "executable"
        connectedSources: []
        onNewData: function(source, data) {
            if (!weatherCard.weatherEnabled || !source || source !== weatherCard.pendingRequest) return;
            weatherCard.pendingRequest = "";
            requestDeadline.stop();
            disconnectSource(source);
            weatherUpdateTimer.restart();
            if (data["exit code"] !== 0) {
                weatherCard.temperature = "—";
                weatherCard.condition = data["exit code"] === 28
                    ? i18n("Weather request timed out") : i18n("Weather unavailable");
                return;
            }
            try {
                const current = JSON.parse(data.stdout).current;
                if (!current || !Number.isFinite(current.temperature_2m)
                        || !Number.isInteger(current.weather_code) || current.weather_code < 0
                        || current.weather_code > 99) throw new Error("weather data");
                weatherCard.temperature = Math.round(current.temperature_2m) + "°C";
                weatherCard.condition = weatherCard.getWeatherDescription(current.weather_code);
                weatherCard.weatherIcon = weatherCard.getWeatherIcon(current.weather_code);
            } catch (e) {
                weatherCard.temperature = "—";
                weatherCard.condition = i18n("Invalid weather data");
            }
        }
    }

    Component.onCompleted: {
        initialized = true;
        refreshSettings();
    }
}
