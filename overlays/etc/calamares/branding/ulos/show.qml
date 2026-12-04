import QtQuick 2.5;
import calamares.slideshow 1.0;

Presentation
{
    id: presentation
    loopSlides: true

    function onActivate() {
        presentation.activatedInCalamares = true;
    }

    function onLeave() {
        presentation.activatedInCalamares = false;
    }

    Timer {
        id: advanceTimer
        interval: 10000
        running: presentation.activatedInCalamares
        repeat: true
        onTriggered: presentation.goToNextSlide()
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0b0f17"
            Image {
                anchors.fill: parent
                source: "slide_01_welcome.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0b0f17"
            Image {
                anchors.fill: parent
                source: "slide_02_nosnap.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0b0f17"
            Image {
                anchors.fill: parent
                source: "slide_03_gaming.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0b0f17"
            Image {
                anchors.fill: parent
                source: "slide_04_gpu.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
        }
    }

    Slide {
        Rectangle {
            anchors.fill: parent
            color: "#0b0f17"
            Image {
                anchors.fill: parent
                source: "slide_05_community.png"
                fillMode: Image.PreserveAspectFit
                smooth: true
                mipmap: true
            }
        }
    }
}
