// Horários locais da barbearia: America/Sao_Paulo (UTC-3).
const OPEN = 9 * 60;
const CLOSE = 19 * 60;
function dayStart(day) {
  if (typeof day !== 'string' || !/^\d{4}-\d{2}-\d{2}$/.test(day)) throw Error('Data inválida.');
  const date = new Date(`${day}T00:00:00-03:00`);
  if (!Number.isFinite(date.getTime()) || date.toISOString().slice(0, 10) !== day) throw Error('Data inválida.');
  return date.getTime();
}
function slots(day, duration, bookings = {}, now = Date.now()) {
  const start = dayStart(day);
  if (!Number.isInteger(duration) || duration <= 0 || duration > CLOSE - OPEN) throw Error('Duração inválida.');
  if (start > now + 90 * 86400000 || start + 86400000 <= now) return [];
  if (new Date(`${day}T12:00:00-03:00`).getUTCDay() === 0) return [];
  const result = [];
  for (let minute = OPEN; minute + duration <= CLOSE; minute += 15) {
    if (start + minute * 60000 <= now) continue;
    if (Object.values(bookings).some(b => minute < b.end && minute + duration > b.start)) continue;
    result.push(minute);
  }
  return result;
}
module.exports = { slots, dayStart };
