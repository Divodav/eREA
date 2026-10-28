async page => {
  await page.locator('.secret').waitFor({timeout:15000});
  return {secret: await page.locator('.secret').textContent()};
}
