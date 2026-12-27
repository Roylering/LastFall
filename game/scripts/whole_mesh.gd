extends Resource
## A whole body as tools/armor_builder/whole.gd makes it. scripts/whole_body.gd puts it on.

@export var skin: Skin
@export var parts := PackedStringArray()      # the parts it stands for
@export var versions: Array = []              # meshes, the finest first
@export var shade: ArrayMesh                  # only casts the shadow
@export var from := {}                        # model file -> its fingerprint when this was made
