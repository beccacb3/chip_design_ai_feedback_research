`timescale 1ns/1ps

module tb_REQ_DATA_MEMORY_WRITE;
    // Parameters matching DUT
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic clk_i, rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    
    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .clk_i(clk_i),
        .rst_i(rst_i)
    );
    
    // Testbench control
    logic [15:0] instruction_mem [0:255];
    logic [7:0] data_mem [0:4095];
    int test_count;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task: Reset DUT
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        @(posedge clk_i);
        #1;
        rst_i = 0;
        @(posedge clk_i);
        #1;
    endtask
    
    // Task: Fetch instruction and wait for ack
    task fetch_instruction();
        // Wait for strobe
        wait(iwb_stb_o === 1);
        // Provide instruction
        iwb_dat_i = instruction_mem[iwb_adr_o];
        iwb_ack_i = 1;
        @(posedge clk_i);
        #1;
        iwb_ack_i = 0;
    endtask
    
    // Task: Handle data write
    task handle_data_write();
        if (dwb_stb_o === 1 && dwb_we_o === 1) begin
            data_mem[dwb_adr_o] = dwb_dat_o;
            dwb_ack_i = 1;
            @(posedge clk_i);
            #1;
            dwb_ack_i = 0;
        end
    endtask
    
    // Task: Execute one instruction
    task execute_instruction();
        fork
            begin
                fetch_instruction();
            end
            begin
                handle_data_write();
            end
        join
        @(posedge clk_i);
        #1;
    endtask
    
    // Task: Load program into instruction memory
    task load_program(input int start_addr, input logic [15:0] prog[], input int size);
        for (int i = 0; i < size; i++) begin
            instruction_mem[start_addr + i] = prog[i];
        end
    endtask
    
    // Test 1: Write to file register (data memory)
    task test_write_to_file();
        logic [15:0] program [0:3];
        logic [7:0] expected_data;
        logic [DSIZ-1:0] target_addr;
        
        $display("Testing write_to_file scenario...");
        
        // Program: MOVWF 0x50 (write WREG to file 0x50)
        // Opcode: 0000 0000 0101 0000 (MOVWF)
        program[0] = 16'b0000_0000_0101_0000;
        program[1] = 16'b0000_0000_0000_0000; // NOP
        program[2] = 16'b0000_0000_0000_0000; // NOP
        program[3] = 16'b0000_0000_0000_0000; // NOP
        
        load_program(0, program, 4);
        reset_dut();
        
        // Execute instructions
        for (int i = 0; i < 4; i++) begin
            execute_instruction();
        end
        
        // Check data memory write
        target_addr = 12'h050;
        expected_data = 8'h00; // WREG initial value after reset
        
        if (data_mem[target_addr] !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_file: data_mem[0x%h] = 0x%h, expected 0x%h", 
                   target_addr, data_mem[target_addr], expected_data);
        end
        
        // Check bus signals during write
        if (dwb_stb_o !== 0 || dwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_file: bus signals not deasserted after write");
        end
        
        $display("PASS: write_to_file scenario");
    endtask
    
    // Test 2: Write to WREG (special function register)
    task test_write_to_wreg();
        logic [15:0] program [0:3];
        logic [7:0] expected_data;
        
        $display("Testing write_to_wreg scenario...");
        
        // Program: MOVLW 0x42 (move literal to WREG)
        // Opcode: 0000 1110 0100 0010
        program[0] = 16'b0000_1110_0100_0010;
        program[1] = 16'b0000_0000_0000_0000; // NOP
        program[2] = 16'b0000_0000_0000_0000; // NOP
        program[3] = 16'b0000_0000_0000_0000; // NOP
        
        load_program(0, program, 4);
        reset_dut();
        
        // Execute instructions
        for (int i = 0; i < 4; i++) begin
            execute_instruction();
        end
        
        // Check WREG write via data bus
        // WREG is at address 0xFFE8
        expected_data = 8'h42;
        
        // Check if data bus was active during write
        // We need to track if a write to WREG address occurred
        // For this test, we check the data memory at WREG address
        if (data_mem[12'hFE8] !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_wreg: WREG = 0x%h, expected 0x%h", 
                   data_mem[12'hFE8], expected_data);
        end
        
        $display("PASS: write_to_wreg scenario");
    endtask
    
    // Test 3: Write to external memory (extended address)
    task test_write_to_ext();
        logic [15:0] program [0:3];
        logic [7:0] expected_data;
        logic [DSIZ-1:0] target_addr;
        
        $display("Testing write_to_ext scenario...");
        
        // Program: MOVWF 0x200 (write WREG to external memory)
        // Using BSR to select bank
        // MOVLB 0x02 (move literal to BSR)
        // Opcode: 0000 0000 0000 0010 (MOVLB)
        program[0] = 16'b0000_0000_0000_0010;
        // MOVWF 0x00 (write WREG to file 0x00 in bank 2)
        program[1] = 16'b0000_0000_0000_0000;
        program[2] = 16'b0000_0000_0000_0000; // NOP
        program[3] = 16'b0000_0000_0000_0000; // NOP
        
        load_program(0, program, 4);
        reset_dut();
        
        // Execute instructions
        for (int i = 0; i < 4; i++) begin
            execute_instruction();
        end
        
        // Check external memory write
        // Bank 2, address 0x00 -> physical address 0x200
        target_addr = 12'h200;
        expected_data = 8'h00; // WREG initial value
        
        if (data_mem[target_addr] !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] write_to_ext: data_mem[0x%h] = 0x%h, expected 0x%h", 
                   target_addr, data_mem[target_addr], expected_data);
        end
        
        $display("PASS: write_to_ext scenario");
    endtask
    
    // Test 4: Data bus active during write
    task test_data_bus_active();
        logic [15:0] program [0:3];
        logic [7:0] expected_data;
        logic data_bus_was_active;
        
        $display("Testing data_bus_active scenario...");
        
        // Program: MOVLW 0x55 (move literal to WREG)
        program[0] = 16'b0000_1110_0101_0101;
        program[1] = 16'b0000_0000_0000_0000; // NOP
        program[2] = 16'b0000_0000_0000_0000; // NOP
        program[3] = 16'b0000_0000_0000_0000; // NOP
        
        load_program(0, program, 4);
        reset_dut();
        
        data_bus_was_active = 0;
        
        // Execute instructions and monitor data bus
        for (int i = 0; i < 4; i++) begin
            // Monitor data bus activity
            if (dwb_stb_o === 1 && dwb_we_o === 1) begin
                data_bus_was_active = 1;
            end
            execute_instruction();
        end
        
        // Check that data bus was active during write
        if (!data_bus_was_active) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: data bus was not active during write");
        end
        
        // Check data was written correctly
        expected_data = 8'h55;
        if (data_mem[12'hFE8] !== expected_data) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: WREG = 0x%h, expected 0x%h", 
                   data_mem[12'hFE8], expected_data);
        end
        
        $display("PASS: data_bus_active scenario");
    endtask
    
    // Main test sequence
    initial begin
        // Initialize memory
        for (int i = 0; i < 256; i++) begin
            instruction_mem[i] = 16'h0000;
        end
        for (int i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end
        
        test_count = 0;
        
        // Run tests
        test_write_to_file();
        test_count++;
        
        test_write_to_wreg();
        test_count++;
        
        test_write_to_ext();
        test_count++;
        
        test_data_bus_active();
        test_count++;
        
        // All tests passed
        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Testbench timeout");
    end
    
endmodule
