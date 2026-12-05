import L from 'leaflet'
import { MapContainer, Marker, TileLayer } from 'react-leaflet'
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

function IncidentMap({ requests }: IncidentMapProps) {
  return (
    <div className="map-frame">
      <MapContainer
        center={[requests[0]?.lat ?? 19.076, requests[0]?.lng ?? 72.8777]}
        zoom={13}
        scrollWheelZoom={false}
        className="leaflet-map"
      >
        <TileLayer
          attribution='&copy; <a href="https://www.openstreetmap.org/copyright">OpenStreetMap</a>'
          url="https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png"
        />
        {requests.map((request) => (
          <Marker
            key={request.id}
            position={[request.lat, request.lng]}
            icon={markerIcon(request.status)}
          />
        ))}
      </MapContainer>
    </div>
  )
}

export default IncidentMap
