class ExamplesController < ApplicationController
  def index; end
  def todo; end
  def chat; end
  def dialog; end
  def team_builder; end
  def shop; end
  def loading; end
  def kanban; end

  def rooms
    @room = Room.order(:name).first
  end
end
