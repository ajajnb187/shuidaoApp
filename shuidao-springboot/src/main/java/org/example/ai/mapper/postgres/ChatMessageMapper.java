package org.example.ai.mapper.postgres;

import java.util.List;

import org.apache.ibatis.annotations.Delete;
import org.apache.ibatis.annotations.Insert;
import org.apache.ibatis.annotations.Mapper;
import org.apache.ibatis.annotations.Param;
import org.apache.ibatis.annotations.Result;
import org.apache.ibatis.annotations.ResultMap;
import org.apache.ibatis.annotations.Results;
import org.apache.ibatis.annotations.Select;
import org.apache.ibatis.annotations.Update;
import org.example.ai.entity.ChatMessage;

/**
 * 消息Mapper - PostgreSQL专用
 * 用于操作chat_messages表
 */
@Mapper
public interface ChatMessageMapper {

    /**
     * 插入新消息（包含图片URL）
     */
    @Insert("INSERT INTO chat_message (message_id, conversation_id, message_type, content, image_url, created_at, deleted) " +
            "VALUES (#{messageId}, #{conversationId}, #{messageType}, #{content}, #{imageUrl}, #{createdAt}, #{deleted})")
    int insert(ChatMessage message);

    /**
     * 根据会话ID查询所有消息
     */
    @Select("SELECT * FROM chat_message WHERE conversation_id = #{conversationId} AND deleted = false ORDER BY created_at ASC")
    @Results(id = "messageResult", value = {
        @Result(property = "messageId", column = "message_id"),
        @Result(property = "conversationId", column = "conversation_id"),
        @Result(property = "messageType", column = "message_type"),
        @Result(property = "content", column = "content"),
        @Result(property = "imageUrl", column = "image_url"),
        @Result(property = "createdAt", column = "created_at"),
        @Result(property = "deleted", column = "deleted")
    })
    List<ChatMessage> selectByConversationId(@Param("conversationId") String conversationId);

    /**
     * 根据消息ID查询消息
     */
    @Select("SELECT * FROM chat_message WHERE message_id = #{messageId} AND deleted = false")
    @ResultMap("messageResult")
    ChatMessage selectById(@Param("messageId") String messageId);

    /**
     * 删除消息（逻辑删除）
     */
    @Update("UPDATE chat_message SET deleted = true WHERE message_id = #{messageId}")
    int deleteById(@Param("messageId") String messageId);

    /**
     * 根据会话ID删除所有消息（逻辑删除）
     */
    @Update("UPDATE chat_message SET deleted = true WHERE conversation_id = #{conversationId}")
    int deleteByConversationId(@Param("conversationId") String conversationId);

    /**
     * 物理删除消息（谨慎使用）
     */
    @Delete("DELETE FROM chat_message WHERE message_id = #{messageId}")
    int physicalDeleteById(@Param("messageId") String messageId);
}
