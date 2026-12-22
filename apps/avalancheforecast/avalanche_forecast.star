load("http.star", "http")
load("render.star", "canvas", "render")
load("schema.star", "schema")
load("time.star", "time")

GNFAC_MAP_LAYER_URL = "https://api.avalanche.org/v2/public/products/map-layer/GNFAC"

# Zone IDs are the stable identifiers published by Avalanche.org's documented
# public map-layer API. Keep the visible names aligned with the official feed.
ZONES = [
    schema.Option(display = "Test mode (select a forecast area)", value = "test-mode"),
    schema.Option(display = "Bridger Range", value = "2819"),
    schema.Option(display = "Cooke City", value = "2827"),
    schema.Option(display = "Island Park", value = "2826"),
    schema.Option(display = "Lionhead Area", value = "2825"),
    schema.Option(display = "Northern Gallatin Range", value = "2821"),
    schema.Option(display = "Northern Madison Range", value = "2822"),
    schema.Option(display = "Southern Gallatin Range", value = "2824"),
    schema.Option(display = "Southern Madison Range", value = "2823"),
]

DANGER_WORDS = [
    ("LOW", "#00cc00", 1),
    ("MODERATE", "#ffff00", 2),
    ("CONSIDERABLE", "#ff9900", 3),
    ("HIGH", "#ff2222", 4),
    ("EXTREME", "#ffffff", 5),
]

def fetch_zone(zone_id, debug = False):
    if debug:
        print("avalancheforecast: requesting %s for zone_id=%s" % (GNFAC_MAP_LAYER_URL, zone_id))

    res = http.get(GNFAC_MAP_LAYER_URL, ttl_seconds = 300)
    if debug:
        body = res.body()
        print("avalancheforecast: response status=%d content_type=%s body_bytes=%d" % (
            res.status_code,
            res.headers.get("Content-Type", "missing"),
            len(body),
        ))
        print("avalancheforecast: response body prefix=%s" % body[:300])

    if res.status_code != 200:
        return None

    data = res.json()
    features = data.get("features", [])
    if debug:
        print("avalancheforecast: parsed feature_count=%d" % len(features))

    for feature in features:
        raw_feature_id = feature.get("id", -1)
        feature_id = str(int(raw_feature_id))
        properties = feature.get("properties", {})
        if debug:
            print("avalancheforecast: feature raw_id=%s normalized_id=%s name=%s" % (
                raw_feature_id,
                feature_id,
                properties.get("name", "missing"),
            ))
        if feature_id == zone_id:
            if debug:
                print("avalancheforecast: matched zone=%s danger_level=%s start_date=%s end_date=%s off_season=%s link=%s" % (
                    properties.get("name", "missing"),
                    properties.get("danger_level", "missing"),
                    properties.get("start_date", "missing"),
                    properties.get("end_date", "missing"),
                    properties.get("off_season", "missing"),
                    properties.get("link", "missing"),
                ))
            return properties

    if debug:
        print("avalancheforecast: no feature matched zone_id=%s" % zone_id)
    return None


def danger_color(props):
    return props.get("color", "#888888")


def compact_zone_name(name):
    names = {
        "Bridger Range": "BRIDGER",
        "Northern Gallatin Range": "N GALLATIN",
        "Northern Madison Range": "N MADISON",
        "Southern Gallatin Range": "S GALLATIN",
        "Southern Madison Range": "S MADISON",
    }
    return names.get(name, name.upper())


def danger_label(props):
    level = props.get("danger_level", -1)
    danger = props.get("danger", "no rating")
    if level < 1 or level > 5:
        return "NO RATING"
    return danger.upper()


def danger_status_widget(danger, color, font, level):
    if level >= 4:
        return render.Box(
            width = canvas.width(),
            height = 16 if canvas.is2x() else 8,
            color = "#ff0000",
            child = render.Row(
                children = [render.Text(danger, font = font, color = "#000000")],
                main_align = "center",
                cross_align = "center",
                expanded = True,
            ),
        )
    return render.Text(danger, font = font, color = color)


def validity_label(props, compact = False):
    if props.get("off_season", False):
        return "OFF SEASON"

    end_date = props.get("end_date")
    if not end_date:
        return "VALIDITY NOT PROVIDED"

    zone = props.get("timezone", "UTC")
    # The API omits an offset and provides the zone separately, so interpret
    # the timestamp in that zone rather than as UTC.
    end_time = time.parse_time(end_date, "2006-01-02T15:04:05", zone)
    now = time.now().in_location(zone)
    if now.unix >= end_time.unix:
        return "FORECAST EXPIRED"
    if compact:
        return "ENDS %s" % end_time.format("Jan 2")
    return "THRU %s %s" % (end_time.format("Jan 2"), end_time.format("3:04 PM"))


def issued_label(props):
    start_date = props.get("start_date")
    if not start_date:
        return "ISSUE TIME NOT PROVIDED"

    zone = props.get("timezone", "UTC")
    issue_time = time.parse_time(start_date, "2006-01-02T15:04:05", zone)
    return "ISSUED %s" % issue_time.format("Jan 2 3:04 PM")


def warning_label(warning):
    if not warning:
        return ""
    if warning.get("product"):
        return "AVALANCHE WARNING"
    return ""


def render_message(message):
    return render.Root(
        child = render.Box(
            width = canvas.width(),
            height = canvas.height(),
            child = render.WrappedText(message, font = "tb-8", color = "#ffffff"),
        ),
    )


def render_centered_column(children):
    return render.Root(
        child = centered_column_widget(children),
    )


def centered_column_widget(children, main_align = "center"):
    return render.Box(
        width = canvas.width(),
        height = canvas.height(),
        child = render.Column(
            children = children,
            main_align = main_align,
            cross_align = "center",
            expanded = True,
        ),
    )


def render_spaced_column(children):
    return render.Root(
        child = centered_column_widget(children, main_align = "space_evenly"),
    )


def render_test_mode(title):
    frames = []
    for danger, color, level in DANGER_WORDS:
        if canvas.is2x():
            children = [
                render.Text(title.upper(), font = "5x8", color = "#ffffff"),
                render.Text("TEST MODE", font = "5x8", color = "#ffffff"),
                danger_status_widget(danger, color, "terminus-16", level),
            ]
        else:
            children = [
                render.Text(title.upper(), font = "tom-thumb", color = "#ffffff"),
                render.Text("TEST MODE", font = "tom-thumb", color = "#ffffff"),
                danger_status_widget(danger, color, "5x8", level),
            ]
        frames.append(centered_column_widget(children))

    return render.Root(
        delay = 2000,
        child = render.Animation(children = frames),
    )


def main(config):
    zone_id = config.get("zone", "test-mode")
    title = config.get("title", "AVALANCHE")
    if not title:
        title = "AVALANCHE"
    debug = config.bool("debug", False)
    if zone_id == "test-mode":
        return render_test_mode(title)

    props = fetch_zone(zone_id, debug)
    if not props:
        return render_message("GNFAC forecast unavailable. Check the official forecast site.")

    zone_name = props.get("name", "Avalanche Forecast")
    validity = validity_label(props)
    if validity == "FORECAST EXPIRED" or validity == "VALIDITY NOT PROVIDED" or validity == "OFF SEASON":
        danger_name = "NO RATING"
        color = "#888888"
        danger_level = -1
    else:
        danger_name = danger_label(props)
        color = danger_color(props)
        danger_level = props.get("danger_level", -1)
    warning = warning_label(props.get("warning"))

    if canvas.is2x():
        children = [
            render.Text(title.upper(), font = "5x8", color = "#ffffff"),
            render.Text(zone_name.upper(), font = "5x8", color = "#ffffff"),
            danger_status_widget(danger_name, color, "terminus-16", danger_level),
        ]
        children.extend([
            render.Text(issued_label(props), font = "5x8", color = "#ffffff"),
            render.Text(validity, font = "5x8", color = "#ffffff"),
        ])
        if warning:
            children.append(render.Text(warning, font = "5x8", color = "#ff3333"))
        return render_spaced_column(children)

    children = [
        render.Text(title.upper(), font = "tom-thumb", color = "#ffffff"),
        render.Text(compact_zone_name(zone_name), font = "tom-thumb", color = "#ffffff"),
        danger_status_widget(danger_name, color, "5x8", danger_level),
        render.Text(validity_label(props, compact = True), font = "tom-thumb", color = "#ffffff"),
    ]
    if warning:
        children.append(render.Text("CHECK FORECAST", font = "tom-thumb", color = "#ff3333"))
    return render_spaced_column(children)


def get_schema():
    return schema.Schema(
        version = "1",
        fields = [
            schema.Text(
                id = "title",
                name = "Display title",
                desc = "Short heading shown at the top of the display.",
                icon = "font",
                default = "AVALANCHE",
            ),
            schema.Dropdown(
                id = "zone",
                name = "Forecast area",
                desc = "Choose a GNFAC zone to show its forecast, or leave Test mode selected to cycle through the danger words.",
                icon = "locationDot",
                default = "test-mode",
                options = ZONES,
            ),
            schema.Toggle(
                id = "debug",
                name = "Debug logging",
                desc = "Log API request and response details during Pixlet rendering.",
                icon = "compress",
                default = False,
            ),
        ],
    )
