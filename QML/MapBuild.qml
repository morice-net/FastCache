// qmllint disable unqualified

import QtQuick
import QtLocation
import QtPositioning

import "JavaScript/Palette.js" as Palette
import "JavaScript/MainFunctions.js" as Functions
import "JavaScript/helper.js" as Helper

Map {
    id: map

    property var selectedCache
    property MapCircle circle
    property MapCircle circleWaypoint
    property MapCircle circleRadius
    property MapFullCacheItem singleCache

    // memorizes the center and the zoom of the map
    property real latCenterMap
    property real lonCenterMap
    property real zoomMap

    property geoCoordinate startCentroid  // pinchHandler

    // Orienting the map using a compass
    readonly property bool compassFollow: fastMap.compassMapButton && !fastMap.mapNorth && main.hasCompass
    readonly property real deviceAzimuth: main.azimutDevice
    property bool compassMoving: false

    onCompassFollowChanged: compassMoving = compassFollow

    // Dead zone: movement only occurs beyond 4°
    onDeviceAzimuthChanged: {
        if (compassFollow && Math.abs(Functions.shortestAngleDelta(map.bearing, deviceAzimuth)) > 4)
            compassMoving = true
    }

    FrameAnimation {
        running: map.compassFollow && map.compassMoving
        onTriggered: {
            const d = Functions.shortestAngleDelta(map.bearing, map.deviceAzimuth)
            if (Math.abs(d) < 0.5) {
                map.compassMoving = false
                return
            }
            map.bearing = Functions.normalizeAngle(map.bearing + d * (1 - Math.exp(-frameTime / 0.2)))
        }
    }

    Component {
        id: fastMapItemComponent
        FastMapItem {}
    }

    Component {
        id: mapFullCacheItemComponent
        MapFullCacheItem {}
    }

    Component {
        id: mapCircleComponent
        MapCircle {}
    }

    activeMapType: supportedMapTypes.length > 0 ? supportedMapTypes[supportedMap()] : activeMapType
    anchors.fill: parent
    zoomLevel: currentZoomlevel

    // When the menu is open, it allows you to darken the background.
    Rectangle {
        id: overlay
        anchors.fill: parent
        color: Palette.black()
        opacity: fastMenu.isMenuVisible() ? 0.8 : 0
        visible: fastMenu.isMenuVisible()

        Behavior on opacity {
            NumberAnimation { duration: 200 }
        }
    }

    PinchHandler {
        id: pinch
        enabled: !userSettings.isMenuVisible() && viewState === "map" && !geocode.geocodeResponseOpened && !fastMenu.isMenuVisible() &&
                 !cachesRecordedLists.opened
        target: null
        rotationAxis.enabled: false
        onActiveChanged: if (active) {
                             map.startCentroid = map.toCoordinate(centroid.position, false)
                         }
        onScaleChanged: (delta) => {
                            currentZoomlevel += Math.log2(delta)
                            map.alignCoordinateToPoint(map.startCentroid, centroid.position)
                        }

    }

    DragHandler {
        enabled: !userSettings.isMenuVisible() && viewState === "map" && !geocode.geocodeResponseOpened && !fastMenu.isMenuVisible() &&
                 !cachesRecordedLists.opened
        target: null
        onTranslationChanged: (delta) => {
                                  map.pan(-delta.x, -delta.y)
                                  if(cachesSingleList.caches.length !== 0) {
                                      fastMap.cachesOnMap = fastMap.countCachesOnMap() // count caches on map
                                  }
                                  Functions.reloadCachesBBox()
                              }
    }

    onZoomLevelChanged: {
        mapScale.updateScale(map.toCoordinate(Qt.point(mapScale.x,mapScale.y)), map.toCoordinate(Qt.point(mapScale.x + mapScale.imageSourceWidth,mapScale.y)))
        if(cachesSingleList.caches.length !== 0)
            fastMap.cachesOnMap = fastMap.countCachesOnMap() // count caches on map
        Functions.reloadCachesBBox()
    }

    onMapReadyChanged: mapScale.updateScale(map.toCoordinate(Qt.point(mapScale.x,mapScale.y)), map.toCoordinate(Qt.point(mapScale.x + mapScale.imageSourceWidth,mapScale.y)))
    minimumZoomLevel: 6.
    maximumZoomLevel: 19.
    onCenterChanged: {
        if(settings.circleMap) {
            if (!circleRadius) {
                createCircleRadius(settings.circleMapRadius)
            } else {
                circleRadius.center = map.center
            }
        }
    }

    Text {
        id: numberCaches
        x: main.width * 0.32
        z: map.z + 3
        anchors.top: parent.top
        font.pointSize: 17
        color: Palette.black()
        font.family: localFont.name
        text: !fastMap.compassMapButton ? listModeText(fastMap.cachesOnMap) : fullCache.type !== "labCache" ?
                                              "Cache   " + fullCache.geocode : "Lab Cache   " + fullCache.geocode.substring(0,10) + "..."
    }

    LoadingPage {
        id: loadingPage
    }

    FastScale {
        id: mapScale
    }

    MouseArea {
        anchors.fill: parent
        onClicked: mapControls.show()
        onPressAndHold: {
            if(!fastMap.compassMapButton && !fastMenuHeader.isFiltersVisible())  // Whether or not to save a cache from the map
                cachesRecordedLists.open()
        }
    }

    PositionMarker {
        id: positionMarker
    }

    MapItemView {
        id: waypointsView
        model: fastMap.compassMapButton ? fullCache.wptsLat.length : 0
        delegate: MapWaypoint {
            z: 1
        }
    }

    MapItemView {
        id: userWaypointsView
        model: fastMap.compassMapButton ? fullCache.userWptsCode.length : 0
        delegate: MapUserWaypoint {
            z: 1
        }
    }

    MapControls {
        id: mapControls
        z: 3
    }

    SelectedCacheItem {
        id: selectedCacheItem
        z: 3
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        onOpacityChanged: {
            if (opacity -1 === 0 )
                hide()
        }
        color: Palette.white().replace("#","#99")
    }

    FastButton {
        id: compassMapSwipeButton
        opacity: 0.85
        font.pointSize: 17
        text: "Voir la\nboussole"
        visible: fastMap.compassMapButton
        anchors.topMargin: 20 + parent.height * 0.05
        anchors.rightMargin: 20
        anchors.top: parent.top
        anchors.right: parent.right
        onClicked: {
            // Map facing north
            map.bearing = 0
            fastMap.mapNorth = true
            fastMap.oldMapNorth = true
            fastMap.compassMapButton = false

            fastMap.mapItem.oneCacheOnMap(fullCache.geocode , false) //makes all caches visible on map
            fastMap.mapItem.allCirclesOnMap(true) // makes all cache circles visible on the map
            // is cache in list of caches?
            if(!fastCache.geocodeInCachesList)
                deleteCacheOnMap() // delete cache on map
            // restores the center and the zoom of the map
            center = QtPositioning.coordinate(latCenterMap , lonCenterMap)
            fastMap.currentZoomlevel = zoomMap

            // delete circle around  waypoint or cache on map
            deleteCircleWaypoint()

            viewState = "fullcache"
            fastCache.swipeToPage(fastCache.compassPageIndex)
        }
    }

    FastButtonIcon {
        id: north
        visible: fastMap.compassMapButton && main.hasCompass
        anchors.left: parent.left
        anchors.leftMargin: 10
        anchors.top: parent.top
        sourceHeight: 20
        sourceWidth: 20
        source: fastMap.oldMapNorth ? "../Image/" + "icon_north.png" : "../Image/" + "icon_compass.png"
        onClicked: {
            fastMap.mapNorth = !fastMap.mapNorth
            fastMap.oldMapNorth = fastMap.mapNorth
            if (fastMap.mapNorth)
                map.bearing = 0
        }
    }

    Item {
        id: littleCompass
        visible: fastMap.compassMapButton
        width: compassMapSwipeButton.width
        anchors.left: compassMapSwipeButton.left
        anchors.top: compassMapSwipeButton.bottom

        Text {
            id:distance
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.leftMargin: 8
            font.family: localFont.name
            font.bold: true
            font.pointSize: 17
            color: Palette.black()
            clip: true
            text: Helper.formatDistance(Math.round(locationSource.distanceTo(QtPositioning.coordinate(fastCache.goalLat ,
                                                                                                      fastCache.goalLon))))
        }

        Image {
            id: smallCompassNeedle
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.rightMargin: 8
            scale: 1.2
            source: "../Image/Compass/compass_mini.png"

            Behavior on rotation {
                NumberAnimation {
                    duration: 200
                    onRunningChanged: {
                        if (!running) {
                            smallCompassNeedle.rotation = Functions.normalizeAngle(smallCompassNeedle.rotation)
                        }
                    }
                }
            }
        }

        function updateRotation() {
            if (!littleCompass.visible || fastCache === undefined || isNaN(locationSource.latitude) || isNaN(locationSource.longitude))
                return
            let azimutToTarget = locationSource.azimuthTo(QtPositioning.coordinate(fastCache.goalLat , fastCache.goalLon))
            if (isNaN(azimutToTarget))
                return
            azimutToTarget = Functions.normalizeAngle(azimutToTarget)
            let targetCompassNeedleRotation = azimutToTarget - main.gpsHeading
            smallCompassNeedle.rotation = Functions.shortestAngle(smallCompassNeedle.rotation, targetCompassNeedleRotation)
        }

        Connections {
            target: main
            function onGpsHeadingChanged() {
                littleCompass.updateRotation()
            }
            function onPositionUpdated() {
                littleCompass.updateRotation()
            }
        }
    }

    function updateCachesOnMap(caches) {
        while(fastMap.currentCacheIndex < caches.length) {
            if (caches[fastMap.currentCacheIndex].lat !== "" && caches[fastMap.currentCacheIndex].lon !== "") {
                let itemMap = fastMapItemComponent.createObject(map, { index: fastMap.currentCacheIndex, z: 1 }) as FastMapItem
                if (itemMap) {
                    cacheItems.push(itemMap)
                    addMapItem(itemMap)
                }

                // add circle or not on the map
                if(settings.circlesCaches)
                    createCircle(caches[fastMap.currentCacheIndex].lat , caches[fastMap.currentCacheIndex].lon)
                fastMap.currentCacheIndex++
            }
        }
        fastMap.cachesOnMap = fastMap.countCachesOnMap()  // count caches on map
    }


    // cache on map
    function addCacheOnMap() {
        singleCache = mapFullCacheItemComponent.createObject(map, { z: 1 }) as MapFullCacheItem
        if (singleCache) {
            addMapItem(singleCache)
        }
    }

    function deleteCacheOnMap() {
        removeMapItem(singleCache)
    }

    // Makes a single cache visible on the map if flag is true, makes all caches visible if not.
    function oneCacheOnMap(geocode , flag) {
        for (let i = 0; i < cacheItems.length; i++) {
            if(cacheItems[i].geocode !== geocode)
                cacheItems[i].visible = !flag
        }
    }

    // Makes all cache circles visible on the map if flag is true, makes all cache circles invisible if not
    function allCirclesOnMap(flag) {
        if(settings.circlesCaches)  {
            for (let i = 0; i < cacheItems.length; i++) {
                circleCacheItems[i].visible = flag
            }
        }
    }

    // create a circle on map around a cache with radius 161m
    function createCircle(lat, lon) {
        circle = mapCircleComponent.createObject(map, {
                                                     center: QtPositioning.coordinate(lat, lon),
                                                     radius: 161.0,
                                                     color: 'red',
                                                     opacity: 0.3,
                                                     z: 0
                                                 }) as MapCircle
        if (circle) {
            fastMap.circleCacheItems.push(circle)
            addMapItem(circle)
        }
    }

    // create circle on map with variable radius
    function createCircleRadius(radius) {
        circleRadius = mapCircleComponent.createObject(map, {
                                                           center: mapItem.center,
                                                           radius: radius * 1000,
                                                           color: 'green',
                                                           opacity: 0.2,
                                                           z: 0
                                                       }) as MapCircle
        if (circleRadius) {
            addMapItem(circleRadius)
        }
    }

    function deleteCircleRadius() {
        removeMapItem(circleRadius)
    }

    // create a circle on map around a waypoint
    function createCircleWaypoint(lat, lon) {
        circleWaypoint = mapCircleComponent.createObject(map, {
                                                             center: QtPositioning.coordinate(lat, lon),
                                                             radius: 6.0,
                                                             color: Palette.turquoise(),
                                                             "border.color": Palette.black(),
                                                             "border.width": 4,
                                                             opacity: 0.6,
                                                             z: 0
                                                         }) as MapCircle
        if (circleWaypoint) {
            fastMap.circleCacheItems.push(circleWaypoint)
            addMapItem(circleWaypoint)
        }
    }

    function deleteCircleWaypoint() {
        removeMapItem(circleWaypoint)
    }

    function supportedMap() {
        //osm
        if (settings.namePlugin === settings.listPlugins[0])
            return Math.min(6, supportedMapTypes.length - 1)
        // googlemaps road map
        if (settings.namePlugin === settings.listPlugins[1] && settings.sat === false)
            return 0
        // googlemaps sat
        if (settings.namePlugin === settings.listPlugins[1] && settings.sat === true)
            return Math.min(3, supportedMapTypes.length - 1)
        // cyclOsm
        if (settings.namePlugin === settings.listPlugins[2])
            return Math.min(6, supportedMapTypes.length - 1)
        return 0
    }

    function listModeText(count) {
        if(main.annexMainState === "cachesActive"){
            return "Carte active (" + count + ")"
        } else if(main.annexMainState === "near"){
            return  "Caches proches (" + count + ")"
        } else if(main.annexMainState === "address" ){
            return  "Par adresse (" + count + ")"
        } else if(main.annexMainState === "coordinates" ){
            return  "Par coordonnées (" + count + ")"
        } else if (main.annexMainState === "pocketQuery") {
            return "Pocket Query (" + count + ")"
        } else if(main.annexMainState === "recorded"){
            return "Caches enregistrées (" + count + ")"
        }
        return "Carte non active (" + count + ")"
    }

    Component.onCompleted: {
        map.center = locationSource
    }
}

