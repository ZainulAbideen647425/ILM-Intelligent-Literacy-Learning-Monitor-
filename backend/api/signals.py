"""Deleting a recording also deletes its audio file (right to withdraw)."""

from django.db.models.signals import post_delete
from django.dispatch import receiver

from .models import Recording


@receiver(post_delete, sender=Recording)
def delete_audio_file(sender, instance: Recording, **kwargs) -> None:
    if instance.audio:
        instance.audio.delete(save=False)
