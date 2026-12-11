# WorkManager (pulled in by the ads SDK) creates its database by reflection. The Room 2.2 rule keeps the class but,
# under R8's strict mode (AGP 9), not its constructor, and the release app crashes at launch without it.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
