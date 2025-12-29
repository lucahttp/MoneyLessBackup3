# MoneyLess Backup 0.3.0
the idea is to give you the chance to backup and free up space in your phone as cheap and easy as possible.

A backup gallery tool focused on iOS devices developed in Flutter.
our aim is to backup and freeup space in your phone by using other cloud provider rather than iCloud (cheaper like OneDrive using a family plan)

## Design


- [View](UI)
    - folder viewer with amount of images in it
    - gallery
        - shows all photos on device or the ones in the selected folder
        - select a photo to see it or zoom it
        - if photos has been uploaded to the cloud download the preview temporaly to be able to see them if connected to internet or download them
- [Logic](Logic)
        - function that saves all the photos to a sqlite db
             - the data must be stored on this format
                 - id
                 - path
                 - size
                 - name
                 - thumbprint or hash to identify the file
                 - internet location
        - view that shows all the rows in the table in a table format
        - button to share db to other apps
- [Cloud](Cloud)
    - save all the photos from the db to onedrive showing a process bar
    - be able to redownload uploaded files by the internetlocation in the db
    - delete uploaded photos from device keeping them on the cloud to free up space



- [Building notes /design notes](https://docs.flutter.dev/cookbook)


```mermaid
graph TD;
    getDevicePhotos-->DB;
    DB-->Gallery;
    DB-->UploadToCloud;
```