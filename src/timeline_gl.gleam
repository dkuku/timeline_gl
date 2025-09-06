import gleam/int
import gleam/list
import gleam/order
import gleam/result
import gleam/string
import gleam/time/calendar
import gleam/time/duration
import gleam/time/timestamp
import lustre
import lustre/attribute.{
  action, class, for, href, id, max, min, name, pattern, placeholder, required,
  selected, src, style, type_, value,
}
import lustre/element.{text}
import lustre/element/html.{
  a, div, form, h1, img, input, label, li, ol, option, p, select, span,
}
import lustre/event

const years = 90

const day_hours = 24

const year_months = 12

const year_weeks = 51

pub type Unit {
  Years
  Months
  Weeks
}

pub type State {
  State(year: Int, month: Int, day: Int, now: timestamp.Timestamp, unit: Unit)
}

type Msg {
  UnitUpdated(unit: String)
  YearUpdated(year: String)
  MonthUpdated(month: String)
  DayUpdated(day: String)
}

pub fn main() {
  let app = lustre.simple(init, update, view)
  let assert Ok(_) = lustre.start(app, "#app", Nil)

  Nil
}

fn init(_flags) {
  let now = timestamp.system_time()
  State(year: 1980, month: 2, day: 10, now: now, unit: Years)
}

fn update(model, msg) {
  case msg {
    UnitUpdated(unit) -> State(..model, unit: string_to_unit(unit))
    YearUpdated(year) ->
      State(..model, year: result.unwrap(int.parse(year), model.year))
    MonthUpdated(month) ->
      State(..model, month: result.unwrap(int.parse(month), model.month))
    DayUpdated(day) ->
      State(..model, day: result.unwrap(int.parse(day), model.day))
    _ -> model
  }
}

fn view(model: State) {
  div([], life(model))
}

fn life(model: State) {
  [title_box(model), dob_form(model), chart(model), credits()]
}

fn title_box(model: State) {
  div([class("title-box")], [
    h1([class("title")], [
      text("Your Life in "),
      label([for("unitbox"), class("unitbox-label visuallyhidden")], [
        text(unit_to_string(model.unit)),
      ]),
    ]),
    select(
      [
        name("unitbox"),
        class("unitbox"),
        id("unitbox"),
        required(True),
        event.on_change(UnitUpdated),
      ],
      [Years, Months, Weeks]
        |> list.map(fn(unit) {
          option(
            [value(unit_to_string(unit)), selected(unit == model.unit)],
            string.capitalise(unit_to_string(unit)),
          )
        }),
    ),
  ])
}

fn dob_form(model: State) {
  form([class("dob"), action("#")], [
    p([class("instruction")], [
      span([class("print-hide")], [text("Enter your ")]),
      text("Date of Birth"),
    ]),
    label([for("month"), class("month-label visuallyhidden")], [text("Month")]),
    select(
      [
        name("month"),
        class("month"),
        id("month"),
        event.on_change(MonthUpdated),
        required(True),
      ],
      list.range(1, 12)
        |> list.map(fn(i) {
          option(
            [value(int.to_string(i)), selected(i == model.month)],
            string.inspect(result.unwrap(
              calendar.month_from_int(i),
              calendar.January,
            )),
          )
        }),
    ),
    label([for("day"), class("visuallyhidden")], [text("Day")]),
    input([
      type_("text"),
      min("1"),
      max("31"),
      class("day"),
      id("day"),
      placeholder(int.to_string(model.day)),
      value(int.to_string(model.day)),
      pattern("\\d{0,2}"),
      event.on_change(DayUpdated),
      required(True),
      required(True),
    ]),
    label([for("year"), class("visuallyhidden")], [text("Day")]),
    input([
      type_("text"),
      class("year"),
      id("year"),
      placeholder(int.to_string(model.year)),
      value(int.to_string(model.year)),
      min("1900"),
      max("2050"),
      pattern("\\d{0,4}"),
      event.on_change(YearUpdated),
      required(True),
    ]),
  ])
}

fn chart_title(model: State) {
  case model.unit {
    Years -> "Years"
    unit ->
      unit
      |> unit_to_string()
      |> string.capitalise()
      |> string.append(" of the year")
  }
}

fn chart(model: State) {
  case model.unit {
    Weeks -> weeks_chart(model)
    Months -> months_chart(model)
    Years -> years_chart(model)
  }
}

fn in_future(model: State, amount: Int) {
  let hours = case model.unit {
    Years -> amount * 365 * day_hours
    Months -> amount * 31 * day_hours
    Weeks -> amount * 7 * day_hours
  }
  let dob = tiemstamp_from_model(model)
  timestamp.compare(timestamp.add(dob, duration.hours(hours)), model.now)
  == order.Gt
}

fn tiemstamp_from_model(model: State) {
  let month =
    model.month
    |> calendar.month_from_int()
    |> result.unwrap(calendar.January)
  let date = calendar.Date(model.year, month, model.day)
  timestamp.from_calendar(
    date,
    calendar.TimeOfDay(0, 0, 0, 0),
    calendar.utc_offset,
  )
}

fn point(model: State, m: Int) {
  case in_future(model, m) {
    False -> li([style("background-color", "red;")], [])
    True -> li([], [])
  }
}

fn years_chart(model: State) {
  ol(
    [class("chart group years")],
    list.range(1, years)
      |> list.map(fn(m) { point(model, m) }),
  )
}

fn months_chart(model: State) {
  ol(
    [class("chart group months")],
    list.range(1, years * year_months)
      |> list.map(fn(m) { point(model, m) }),
  )
}

fn weeks_chart(model: State) {
  let points =
    list.range(1, years * year_weeks) |> list.map(fn(m) { point(model, m) })
  ol(
    [class("chart group weeks")],
    list.append(weeks_chart_additional(model), points),
  )
}

fn weeks_chart_additional(model: State) {
  [
    div([class("x-axis")], [
      label([class("weeks--x-label")], [
        text(chart_title(model)),
        img([src("images/arrow-right.svg"), class("weeks--x-arrow")]),
        div(
          [class("markers weeks--x-markers")],
          list.range(0, 50 / 5)
            |> list.map(fn(i) { span([], [text(int.to_string(i * 5))]) }),
        ),
      ]),
    ]),
    div([class("y-axis")], [
      label([class("weeks--y-label")], [
        img([src("images/arrow-left.svg"), class("weeks--y-arrow")]),
        text("Age"),
      ]),
      div(
        [class("markers weeks--y-markers")],
        list.range(0, years / 5)
          |> list.map(fn(i) { span([], [text(int.to_string(i * 5))]) }),
      ),
    ]),
  ]
}

fn credits() {
  div([class("credits")], [
    p([], [
      text("Based on the "),
      a([href("https://www.bryanbraun.com/your-life/weeks.html")], [
        text("Your Life in Weeks"),
      ]),
      text(" by Bryan Braun "),
      a([href("https://github.com/bryanbraun/your-life")], [
        text("source code"),
      ]),
      p([], [
        text("Which is based on the "),
        a([href("http://waitbutwhy.com/2014/05/life-weeks.html")], [
          text("Your Life in Weeks"),
        ]),
        text(" post by Tim Urban, from "),
        a([href("http://waitbutwhy.com/")], [text("Wait But Why")]),
        text("."),
      ]),
      p([class("print-hide")], [
        text("Gleam Port by Daniel Kukula "),
        a([href("https://github.com/dkuku/timeline_gl")], [
          text("See the code on Github."),
        ]),
      ]),
      p([class("print-hide")], [
        a([href("javascript:window.print()")], [text("Print this page.")]),
      ]),
    ]),
  ])
}

fn unit_to_string(unit: Unit) {
  case unit {
    Years -> "years"
    Months -> "months"
    Weeks -> "weeks"
  }
}

fn string_to_unit(unit: String) {
  case unit {
    "years" -> Years
    "months" -> Months
    "weeks" -> Weeks
    _ -> Years
  }
}
