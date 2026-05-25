enum TimePickerStyle { analog, digital }

extension TimePickerStyleStorage on TimePickerStyle {
  String get storageKey {
    return switch (this) {
      TimePickerStyle.analog => 'analog',
      TimePickerStyle.digital => 'digital',
    };
  }
}

TimePickerStyle fromStorageKey(String? storageKey) {
  return switch (storageKey) {
    'digital' => TimePickerStyle.digital,
    'analog' || _ => TimePickerStyle.analog,
  };
}

TimePickerStyle timePickerStyleFromStorageKey(String? storageKey) {
  return fromStorageKey(storageKey);
}
