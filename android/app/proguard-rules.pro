
-keep class com.sqlpxc.clash341.models.** { *; }

-keep class com.sqlpxc.clash341.service.models.** { *; }

# Gson serializes the observation and its run identity by field name.
-keep class com.sqlpxc.clash341.ServiceStateMachine$Observation { *; }
-keep class com.sqlpxc.clash341.common.RunId { *; }
