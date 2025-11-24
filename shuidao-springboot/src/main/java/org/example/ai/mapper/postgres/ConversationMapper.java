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
import org.example.ai.entity.ChatConversation;

/**
 * 会话Mapper - PostgreSQL专用
 * 用于操作chat_conversations表
 */
@Mapper
public interface ConversationMapper {

    /**
     * 插入新会话
     */
    @Insert("INSERT INTO chat_conversation (conversation_id, user_id, title, type, detection_id, message_count, last_message, created_at, last_active_at, deleted) " +
            "VALUES (#{conversationId}, #{userId}, #{title}, #{type}, #{detectionId}, #{messageCount}, #{lastMessage}, #{createdAt}, #{lastActiveAt}, #{deleted})")
    int insert(ChatConversation conversation);

    /**
     * 根据ID查询会话
     */
    @Select("SELECT * FROM chat_conversation WHERE conversation_id = #{conversationId} AND deleted = false")
    @Results(id = "conversationResult", value = {
        @Result(property = "conversationId", column = "conversation_id"),
        @Result(property = "userId", column = "user_id"),
        @Result(property = "title", column = "title"),
        @Result(property = "type", column = "type"),
        @Result(property = "detectionId", column = "detection_id"),
        @Result(property = "messageCount", column = "message_count"),
        @Result(property = "lastMessage", column = "last_message"),
        @Result(property = "createdAt", column = "created_at"),
        @Result(property = "lastActiveAt", column = "last_active_at"),
        @Result(property = "deleted", column = "deleted")
    })
    ChatConversation selectById(@Param("conversationId") String conversationId);

    /**
     * 根据用户ID查询所有会话
     */
    @Select("SELECT * FROM chat_conversation WHERE user_id = #{userId} AND deleted = false ORDER BY last_active_at DESC")
    @ResultMap("conversationResult")
    List<ChatConversation> selectByUserId(@Param("userId") Long userId);

    /**
     * 更新会话信息
     */
    @Update("UPDATE chat_conversation SET title = #{title}, message_count = #{messageCount}, last_message = #{lastMessage}, last_active_at = #{lastActiveAt} " +
            "WHERE conversation_id = #{conversationId}")
    int update(ChatConversation conversation);

    /**
     * 删除会话（逻辑删除）
     */
    @Update("UPDATE chat_conversation SET deleted = true WHERE conversation_id = #{conversationId}")
    int deleteById(@Param("conversationId") String conversationId);

    /**
     * 物理删除会话（谨慎使用）
     */
    @Delete("DELETE FROM chat_conversation WHERE conversation_id = #{conversationId}")
    int physicalDeleteById(@Param("conversationId") String conversationId);
}
