import assert from 'node:assert/strict'
import test from 'node:test'
import { sortByPriority } from '../src/priority.ts'
import type { SosRequest } from '../src/types.ts'

function request(
  id: string,
  emergencyType: string,
  createdAt: string,
  status: SosRequest['status'] = 'new',
): SosRequest {
  return {
    id,
    name: `Test ${id}`,
    emergencyType,
    bloodGroup: 'TEST',
    lat: 0,
    lng: 0,
    locationAgeSeconds: 0,
    createdAt: new Date(createdAt),
    status,
  }
}

test('puts trapped and cardiac emergencies first, oldest first within that group', () => {
  const regular = request('regular', 'Medical assistance', '2026-01-01T00:00:00Z')
  const trapped = request('trapped', 'Person trapped', '2026-01-01T00:02:00Z')
  const cardiac = request('cardiac', 'Cardiac emergency', '2026-01-01T00:01:00Z')

  assert.deepEqual(
    sortByPriority([regular, trapped, cardiac]).map(({ id }) => id),
    ['cardiac', 'trapped', 'regular'],
  )
})

test('sorts resolved requests last, while keeping chronological order within groups', () => {
  const resolvedUrgent = request('resolved-urgent', 'Cardiac emergency', '2026-01-01T00:00:00Z', 'resolved')
  const routineNewer = request('routine-newer', 'Medical assistance', '2026-01-01T00:02:00Z')
  const routineOlder = request('routine-older', 'Medical assistance', '2026-01-01T00:01:00Z')
  const cardiac = request('cardiac', 'Cardiac emergency', '2026-01-01T00:03:00Z')

  assert.deepEqual(
    sortByPriority([resolvedUrgent, routineNewer, cardiac, routineOlder]).map(({ id }) => id),
    ['cardiac', 'routine-older', 'routine-newer', 'resolved-urgent'],
  )
})

test('returns a sorted copy without mutating the original array', () => {
  const requests = [
    request('routine', 'Medical assistance', '2026-01-01T00:01:00Z'),
    request('trapped', 'Trapped person', '2026-01-01T00:02:00Z'),
  ]
  const originalOrder = requests.map(({ id }) => id)

  const sorted = sortByPriority(requests)

  assert.deepEqual(sorted.map(({ id }) => id), ['trapped', 'routine'])
  assert.deepEqual(requests.map(({ id }) => id), originalOrder)
  assert.notStrictEqual(sorted, requests)
})
