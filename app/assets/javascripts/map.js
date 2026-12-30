var markers = []
var routes = []

function updateMap() {
  var table = $('table.locations tbody')
  var tableRef = document.getElementById('team-locations')

  $.ajax({
    type: 'GET',
    url: window.location.pathname.replace(/\/$/, '') + '/update',
    dataType: 'json'
  }).fail(function (xhr) {
    /* Logged out: reload, which goes to the login page and back here after. */
    if (xhr.status === 401) { window.location.reload() }
  }).done(function evaluate(data) {
    var index = 0

    /* Clear down ready for new data */
    markers.forEach(function (e) { e.map = null })
    routes.forEach(hideRoute)
    $(table).children('tr').remove()

    $.each(data.locations || [], function (_, value) {
      route = value.route
      value = value.latest
      var ts = new Date(value.timestamp).toLocaleString('en-GB', { timeZone: 'Europe/London' })

      /* text() shows a tracker's data as it is, even if it contains HTML. */
      var row = $('<tr>').appendTo(table)
      var cells = [
        value.team_number, ts, value.latitude, value.longitude,
        value.speed, value.battery, value.rssi, value.mobile_number
      ]
      cells.forEach(function (cell) { $('<td>').text(cell).appendTo(row) })

      var position = {
        lat: parseFloat(value.latitude),
        lng: parseFloat(value.longitude)
      }

      var routeCoordinates = route.map(function(e) {
        return {
          lat: parseFloat(e.latitude),
          lng: parseFloat(e.longitude)
        }
      })

      // routeColour = '#' + Math.floor(Math.random()*16777215).toString(16)
      routes[index] = {
        line: new google.maps.Polyline({
          path: routeCoordinates,
          geodesic: true,
          strokeColor: 'green',
          strokeOpacity: 1.0,
          strokeWeight: 2
        }),
        /* A small green dot at each reported position, hidden with the line. */
        dots: route.map(function (e, i) {
          var time = new Date(e.timestamp).toLocaleString('en-GB', { timeZone: 'Europe/London' })
          return routeDot(routeCoordinates[i], time)
        })
      }

      var info = '<b>Team:</b> ' + value.team_number + '<br><b>Time:</b> ' + ts

      /* Add event listener to the row just appended (last row in table)    */
      /* which will pan to that location in the map and show the route      */
      var currentRow = tableRef.rows[tableRef.rows.length - 1]
      var teamPosition = new google.maps.LatLng(position.lat, position.lng)
      var route = routes[index]

      currentRow.addEventListener('click', function () {
        routes.forEach(hideRoute)
        showRoute(route)
        map.panTo(teamPosition)
        // map.setZoom(15)
      })

      markers[index] = addMarker(map, position, value.team_number, 'green', info)
      // markers[index] = addMarker(map, position, value.team_number, routeColour, info)
      index++
    })

    $.each(data.goals || [], function (_, value) {
      var info = ''
      var position = gridref2latlon(value.grid_reference.toString())

      info += '<b>Grid Ref:</b> ' + value.grid_reference + '<br>'
      info += '<b>Description:</b> ' + escapeHtml(value.description) + '<br>'

      info += value.points_value.map(function (e) {
        var start = e.start ? ' (Start)' : ''
        var compulsory = e.compulsory ? ' (Compulsory)' : ''
        var type = start + compulsory
        return '<b>' + e.time_allowed + ' Hour:</b> ' + e.points_value + ' points' + type + '<br>'
      }).join('')

      var colour = value.points_value.some(function (e) {
        return (e.start || e.compulsory) === true
      }) ? 'purple' : 'red'
      markers[index] = addMarker(map, position, value.number, colour, info)
      index++
    })
  })
}

function escapeHtml(text) {
  return $('<div>').text(text).html()
}

function routeDot(pos, time) {
  var dot = document.createElement('div')
  dot.style.width = '8px'
  dot.style.height = '8px'
  dot.style.borderRadius = '50%'
  dot.style.backgroundColor = 'green'

  /* The title shows the time as a tooltip when hovering over the dot. */
  return new google.maps.marker.AdvancedMarkerElement({
    map: null,
    position: new google.maps.LatLng(pos.lat, pos.lng),
    content: dot,
    title: time,
    anchorLeft: '-50%',
    anchorTop: '-50%'
  })
}

function showRoute(route) {
  route.line.setMap(map)
  route.dots.forEach(function (dot) { dot.map = map })
}

function hideRoute(route) {
  route.line.setMap(null)
  route.dots.forEach(function (dot) { dot.map = null })
}

function addMarker(map, pos, num, color, info) {
  var infowindow = new google.maps.InfoWindow({
    content: info
  })
  var pin = new google.maps.marker.PinElement({
    background: color,
    borderColor: color,
    glyphColor: '#FFF',
    glyphText: num.toString(),
    scale: 0.7 /* 70% of the default pin size */
  })
  var marker = new google.maps.marker.AdvancedMarkerElement({
    map: map,
    position: new google.maps.LatLng(pos.lat, pos.lng),
    title: num.toString(),
    gmpClickable: true
  })
  marker.append(pin)
  marker.infowindow = infowindow
  marker.addEventListener('gmp-click', function () {
    return infowindow.open({ map: map, anchor: marker })
  })

  return marker
}

function gridref2latlon(gridref) {
  var split = gridref.split('-')
  var easting = '3' + split[0] + '0'
  var northing = '1' + split[1] + '0'

  var osgb = new GT_OSGB()
  osgb.setGridCoordinates(easting, northing)
  var wgs84 = osgb.getWGS84()

  return {
    lat: wgs84.latitude,
    lng: wgs84.longitude
  }
}

var map

/* Called by the Google Maps script when it has loaded (callback=initMap). Plain
   promises rather than async/await: Uglifier only understands ES5, so async
   functions stop `assets:precompile`. */
function initMap() {
  google.maps.importLibrary('marker').then(setUpMap)
}

function setUpMap() {
  var center = new google.maps.LatLng(51.593418, -2.399274)
  map = new google.maps.Map(document.getElementById('map'), {
    center: center,
    zoom: 12,
    mapId: document.getElementById('map').dataset.mapId,
  })

  updateMap()
  setInterval(updateMap, 150000)

  /* Close all info windows when clicking on map */
  google.maps.event.addListener(map, 'click', function (event) {
    markers.forEach(function (e) {
      e.infowindow.close()
    })
  })

  /* Show and track user's location */
  if ('geolocation' in navigator === false) {
    showLocationError("Your location isn't shown, as this browser doesn't support it.")
    return
  }

  var locationDot = document.createElement('div')
  locationDot.style.width = '12px'
  locationDot.style.height = '12px'
  locationDot.style.borderRadius = '50%'
  locationDot.style.backgroundColor = 'blue'

  var myLocation = new google.maps.marker.AdvancedMarkerElement({
    map: map,
    content: locationDot,
    anchorLeft: '-50%',
    anchorTop: '-50%'
  })

  navigator.geolocation.watchPosition(
    function (pos) {
      var lat = pos.coords.latitude
      var long = pos.coords.longitude
      myLocation.position = new google.maps.LatLng(lat, long)
      $('#location-error').addClass('hidden')
    },
    function (err) {
      if (err.code === err.PERMISSION_DENIED) {
        showLocationError("Your location isn't shown, as this site doesn't have permission to use it. " +
                          "You can allow it in your browser's settings.")
      } else {
        showLocationError("Your location can't be found at the moment. The map will keep trying.")
      }
    }
  )
}

function showLocationError(message) {
  $('#location-error').text(message).removeClass('hidden')
}
