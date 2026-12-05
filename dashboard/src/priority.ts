import type { SosRequest } from './types.ts'

const urgentEmergency = /\b(trapped|cardiac)\b/i

function priorityGroup(request: SosRequest): number {
  if (request.status === 'resolved') return 2
  return urgentEmergency.test(request.emergencyType) ? 0 : 1
}

export function sortByPriority(requests: readonly SosRequest[]): SosRequest[] {
  return [...requests].sort((first, second) => {
    const groupDifference = priorityGroup(first) - priorityGroup(second)
    if (groupDifference !== 0) return groupDifference
    return first.createdAt.getTime() - second.createdAt.getTime()
  })
}
