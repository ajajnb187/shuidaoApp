package org.example.toolmcp;

import org.example.toolmcp.tool.*;
import org.mybatis.spring.annotation.MapperScan;
import org.springframework.ai.tool.ToolCallbackProvider;
import org.springframework.ai.tool.method.MethodToolCallbackProvider;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.context.annotation.Bean;

@SpringBootApplication
@MapperScan("org.example.toolmcp.mapper")
//@EnableMcpService
public class ToolMcpApplication {

	public static void main(String[] args) {
		SpringApplication.run(ToolMcpApplication.class, args);
	}
	@Bean
	public ToolCallbackProvider calculatorTools(CalculatorTool calculatorTool,
												ImageSearchTool imageSearchTool,
												WeatherTool weatherTool,
												DiseaseSimilarityMatcherTool diseaseSimilarityMatcherTool,
												OptimalSprayTimingTool optimalSprayTimingTool,
												PesticideDosageCalculatorTool pesticideDosageCalculatorTool,
												PesticideDatabaseTool pesticideDatabaseTool){
		return MethodToolCallbackProvider.builder()
				.toolObjects(calculatorTool,
						imageSearchTool,
						weatherTool,
						diseaseSimilarityMatcherTool,
						optimalSprayTimingTool,
						pesticideDosageCalculatorTool,
						pesticideDatabaseTool)
				.build();
	}


}
