import L from 'leaflet'
import { useEffect, useMemo } from 'react'
import { MapContainer, Marker, Popup, TileLayer, useMap } from 'react-leaflet'
import type { SosRequest, Status } from '../types'

interface IncidentMapProps {
  requests: SosRequest[]
}

function markerIcon(status: Status): L.DivIcon {
  return L.divIcon({
    className: 'sos-marker-wrap',
    html: `<span class="sos-map-pin sos-map-pin-${status}" aria-hidden="true"></span>`,
    iconSize: [28, 28],
    iconAnchor: [14, 23],
  })
}

function MapViewport({ requests }: IncidentMapProps) {
  const map = useMap()

  useEffect(() => {
    const positions = requests.flatMap((request) => (
      request.locationAvailable && request.lat !== null && request.lng !== null
        ? [L.latLng(request.lat, request.lng)]
        : []
    ))

    if (positions.length === 1) {
      map.flyTo(positions[0], 15, { duration: 0.5 })
    } else if (positions.length > 1) {
      map.fitBounds(L.latLngBounds(positions), { padding: [36, 36], maxZoom: 15 })
    }
  }, [map, requests])

  return null
}

function IncidentMap({ requests }: IncidentMapProps) {
  const locatedRequests = useMemo(
    () => requests.filter((request) => (
      request.locationAvailable && request.lat !== null && request.lng !== null
    )),
    [requests],
  )

  return (
    <div className="map-frame">
      <MapContainer
        center={[19.076, 72.8777]}
        zoom={5}
        scrollWheelZoom={false}
        className="leaflet-map"
      >
        <MapViewport requests={locatedRequests} />
        <TileLayer
          attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
          url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
        />
        {locatedRequests.map((request) => (
          <Marker
            key={request.id}
            position={[request.lat!, request.lng!]}
            icon={markerIcon(request.status)}
          >
            <Popup>
              <strong>{request.name}</strong><br />
              {request.lat!.toFixed(6)}, {request.lng!.toFixed(6)}
            </Popup>
          </Marker>
        ))}
      </MapContainer>
      {locatedRequests.length === 0 && (
        <p className="map-empty-message" role="status">
          No active SOS request has a valid location to display.
        </p>
      )}
    </div>
  )
}

export default IncidentMap
