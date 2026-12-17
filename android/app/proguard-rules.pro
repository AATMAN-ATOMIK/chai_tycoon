# Prevent R8 from removing Room database constructors
-keep class * extends androidx.room.RoomDatabase {
    <init>();
}

# Keep WorkManager database implementation
-keep class androidx.work.impl.WorkDatabase_Impl {
    *;
}