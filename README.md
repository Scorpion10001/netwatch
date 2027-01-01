# netwatch

Alerts you when an unknown device joins your network.

## Setup

Linux, bash 4.4+ and arp-scan: `sudo apt install arp-scan`

## Usage

```bash
sudo ./netwatch.sh scan                                   # who is here now
./netwatch.sh trust aa:bb:cc:dd:ee:ff "my phone"          # name a device
sudo ./netwatch.sh watch                                  # alert on changes
sudo ./netwatch.sh watch wlan0                            # pick an interface
```


## Limitations

- MAC addresses can be spoofed, and many phones randomise them.
- Guest networks may hide devices from each other.
- Only sees your local network segment.

Use only on networks you own or have permission to monitor.
