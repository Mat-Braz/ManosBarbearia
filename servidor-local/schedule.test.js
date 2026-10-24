const { test } = require('node:test');
const assert = require('node:assert/strict');
const { slots, dayStart } = require('./schedule');
const day = '2030-01-07'; // Segunda-feira.
const now = dayStart(day) - 86400000;
test('intervalos respeitam duração, fechamento e domingo', () => {
  const available = slots(day, 60, {}, now);
  assert.equal(available[0], 540);
  assert.equal(available.at(-1), 1080);
  assert.deepEqual(slots('2030-01-06', 30, {}, now), []);
  assert.throws(() => slots(day, 0, {}, now));
  assert.throws(() => slots(day, 601, {}, now));
});
test('bloqueia qualquer sobreposição e permite intervalos adjacentes', () => {
  const available = slots(day, 45, { a: { start: 600, end: 660 } }, now);
  assert(available.includes(555));
  assert(!available.includes(570));
  assert(!available.includes(600));
  assert(!available.includes(645));
  assert(available.includes(660));
});
test('não oferece passado nem além de 90 dias', () => {
  assert(!slots(day, 30, {}, dayStart(day) + 600 * 60000).includes(600));
  assert.deepEqual(slots(day, 30, {}, dayStart(day) + 86400000), []);
  assert.deepEqual(slots(day, 30, {}, now - 91 * 86400000), []);
});
test('rejeita datas inválidas e caminhos', () => {
  for (const date of ['2030-02-30', '../private', null, '07/01/2030']) assert.throws(() => dayStart(date));
});
