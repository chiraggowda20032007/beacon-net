export const SOS_REQUEST_ADDED_EVENT = 'beaconnet:sos-request-added'

interface SosRequestAddedDetail {
  requestId: string
}

export function publishSosRequestAdded(requestId: string): void {
  window.dispatchEvent(
    new CustomEvent<SosRequestAddedDetail>(SOS_REQUEST_ADDED_EVENT, {
      detail: { requestId },
    }),
  )
}

export function listenForSosRequestAdded(
  listener: (requestId: string) => void,
): () => void {
  const handleEvent = (event: Event) => {
    const detail = (event as CustomEvent<SosRequestAddedDetail>).detail
    listener(detail.requestId)
  }

  window.addEventListener(SOS_REQUEST_ADDED_EVENT, handleEvent)
  return () => window.removeEventListener(SOS_REQUEST_ADDED_EVENT, handleEvent)
}
