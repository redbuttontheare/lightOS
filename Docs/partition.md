# Partition manager

ComputerCraft does not expose an API for creating physical disk partitions.
lightOS therefore treats each inserted disk in a disk drive as one logical
partition. The manager does not format disks or delete their files.

The partition record is stored on the disk itself as `.parttion.cfg` at its
mount root.

Commands:

```text
partition list
partition create <drive> <name>
partition info <drive>
partition rename <drive> <name>
```

Use the drive side shown by `partition list` (for example, `left`) or its mount
path (for example, `/disk`) as `<drive>`. Names may contain letters, numbers,
underscores, dots, and hyphens, up to 32 characters.
