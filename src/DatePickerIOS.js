import React, { useCallback } from 'react'
import { StyleSheet } from 'react-native'
import { useModal } from './modal'
import { getNativeComponent } from './modules'

const NativeComponent = getNativeComponent()

/** @type {React.FC<PlatformPickerProps>} */
export const DatePickerIOS = (props) => {
  const { onDateChange, onStateChange } = props
  const onChange = useCallback(
    /** @param {{ nativeEvent: { timestamp: number, spinning?: boolean } }} event */
    (event) => {
      const { timestamp, spinning } = event.nativeEvent
      if (spinning) {
        onStateChange?.('spinning')
        return
      }
      onDateChange?.(new Date(timestamp))
      onStateChange?.('idle')
    },
    [onDateChange, onStateChange]
  )

  /** @type {NativeProps}  */
  const modifiedProps = {
    ...props,
    onChange,
    observeWheelMotion: onStateChange != null,
    style: [styles.datePickerIOS, props.style],
    date: props.date ? props.date.toISOString() : undefined,
    locale: props.locale ? props.locale : undefined,
    maximumDate: props.maximumDate ? props.maximumDate.toISOString() : undefined,
    minimumDate: props.minimumDate ? props.minimumDate.toISOString() : undefined,
    theme: props.theme ? props.theme : 'auto',
  }

  useModal({ props: modifiedProps, id: undefined })

  if (props.modal) return null

  return (
    <NativeComponent
      {...modifiedProps}
      onStartShouldSetResponder={() => true}
      onResponderTerminationRequest={() => false}
    />
  )
}

const styles = StyleSheet.create({
  datePickerIOS: {
    height: 216,
    width: 310,
  },
})
