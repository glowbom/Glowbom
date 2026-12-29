# Drama series ZIP

Choose **Import series** and open one ZIP file with **drama.json** at the root. Preview the series and choose **Save as copy** or **Cancel**. You can also import a script-only JSON file. In the browser app, **Download series ZIP** exports the current series with all its attachments. **Customize** lets you change the script, attach local images or videos and export an edited ZIP.

## Make a series

Use this file as drama.json. Remove the media field if you do not include the image.

```json
{
  "app": "drama",
  "version": 1,
  "config": {
    "title": "Drama",
    "series": "Closing Time",
    "genre": "Mystery",
    "synopsis": "A stranger arrives as the bakery closes.",
    "theme": {
      "accent": "#9c3031",
      "palette": "sand",
      "font": "serif",
      "appearance": "dark",
      "icon": "film"
    },
    "episodes": [
      {
        "title": "A familiar face",
        "scenes": [
          {
            "speaker": "Mina",
            "text": "Dad? We buried you last winter.",
            "seconds": 5,
            "media": "images/shop.webp"
          },
          {
            "speaker": "",
            "text": "The key turned again.",
            "seconds": 4
          }
        ]
      }
    ]
  }
}
```

## File rules

- Include drama.json and only the files its scenes use. ZIP the contents of the folder, without a parent folder. Use Store (no compression) for images and videos. Deflate also works on browsers that support it.
- Use relative file names like images/hall.jpg and clips/ending.mp4. Separate folders with /. Start each part with an English letter, digit, _ or -. Inside a name you can also use spaces and periods. Use lowercase extensions and a path of at most 160 characters. No web links, passwords, duplicate files, nested archives, code or symbolic links.
- The ZIP can be up to 1 GiB. Allow 1 MiB for the manifest and ZIP overhead. Up to 200 media files, 256 total entries including folders. Keep deflated media under 128 MiB in total after decompression.
- Use JPG, JPEG, PNG or WebP up to 20 MiB each. For video use MP4 or WebM up to 512 MiB each. Browser codec support varies. Keep originals on disk. Try one episode at a time on devices with limited storage.
- drama.json must be UTF-8, at most 256 KiB. Use only these fields. The build includes schema.json, starter.json and example.json.
- Use 1 to 24 episodes, each with 1 to 40 scenes. One caption per scene. Use 1 to 500 characters for text. A blank speaker means narration. Use at most 40 characters for speaker. Set seconds from 1 to 120 as a whole number. A video plays to the end instead. Omit media to show the background.
- Use up to 40 characters for title and genre, 72 for series and episode titles and 360 for synopsis. Write each on one line. Keep the theme fields. Choose lagoon, sand, lilac or slate for palette, sans, serif or mono for font, film, play, clapper or tv for icon, and light, dark or system for appearance. Use a six-digit hex accent color.
- Keep the optional config.logo from an export unchanged or omit it. Use **Upload icon** to make a small PNG.
- ZIP exports include the script, assigned media and setup. JSON exports and copied instructions contain the script, file names and app icon, without the attached files. Playback progress stays local. Review anything you send to an agent.

