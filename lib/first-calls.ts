/** One first recorded call per lead (or per rep/lead), before date filtering. */
export function firstCalls<T extends { lead_id: string | null; called_at: string; logged_by?: string | null; id?: string }>(rows: T[], perRep = false): T[] {
  const first = new Map<string, T>()
  for (const row of rows) {
    if (!row.lead_id) continue
    const key = perRep ? `${row.logged_by ?? ''}:${row.lead_id}` : row.lead_id
    const previous = first.get(key)
    if (!previous || Date.parse(row.called_at) < Date.parse(previous.called_at) ||
      (row.called_at === previous.called_at && (row.id ?? '') < (previous.id ?? ''))) first.set(key, row)
  }
  return [...first.values()]
}
export function inCallPeriod<T extends { called_at: string }>(rows: T[], start: string, end: string): T[] {
  return rows.filter(row => Date.parse(row.called_at) >= Date.parse(start) && Date.parse(row.called_at) < Date.parse(end))
}

const callDay = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/New_York' })
/** One call per rep/lead/day, recalls on later days included — the dashboard and Call Mode basis. */
export function dailyCalls<T extends { lead_id: string | null; called_at: string; logged_by?: string | null; id?: string }>(rows: T[]): T[] {
  const byDay = new Map<string, T[]>()
  for (const row of rows) {
    const day = callDay.format(new Date(row.called_at))
    const group = byDay.get(day)
    if (group) group.push(row)
    else byDay.set(day, [row])
  }
  return [...byDay.values()].flatMap(group => firstCalls(group, true))
}
