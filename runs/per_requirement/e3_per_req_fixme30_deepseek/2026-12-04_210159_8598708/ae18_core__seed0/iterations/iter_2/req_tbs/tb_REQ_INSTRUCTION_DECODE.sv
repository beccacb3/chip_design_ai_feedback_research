`timescale 1ns/1ps

module tb_REQ_INSTRUCTION_DECODE;
    // DUT parameters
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
    int test_count = 0;
    logic [15:0] instruction;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT with proper initialization
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        // Hold reset for multiple clock cycles
        repeat (4) @(negedge clk_i);
        rst_i = 0;
        // Wait for DUT to initialize
        repeat (4) @(negedge clk_i);
    endtask
    
    // Task to wait for instruction fetch with timeout
    task wait_for_ifetch(output [ISIZ-1:0] addr);
        int timeout_count;
        timeout_count = 0;
        // Wait for strobe with timeout
        while (iwb_stb_o !== 1) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Timeout waiting for instruction fetch strobe");
            end
        end
        addr = iwb_adr_o;
    endtask
    
    // Task to fetch an instruction with proper Wishbone handshake
    task fetch_instruction(input [15:0] instr);
        logic [ISIZ-1:0] fetch_addr;
        int timeout_count;
        
        // Wait for DUT to assert strobe
        wait_for_ifetch(fetch_addr);
        
        // Drive instruction data and acknowledge
        @(negedge clk_i);
        iwb_dat_i = instr;
        iwb_ack_i = 1;
        
        // Wait for DUT to deassert strobe with timeout
        timeout_count = 0;
        while (iwb_stb_o !== 0) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Timeout waiting for instruction fetch completion");
            end
        end
        
        @(negedge clk_i);
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
    endtask
    
    // Task to handle data memory read access with timeout
    task handle_data_read(input [DSIZ-1:0] expected_addr, input [7:0] read_data);
        int timeout_count;
        timeout_count = 0;
        
        // Wait for DUT to assert data strobe with timeout
        while (dwb_stb_o !== 1) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Timeout waiting for data strobe");
            end
        end
        
        // Check address and write enable
        if (dwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Expected read operation");
        end
        if (dwb_adr_o !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Wrong address, expected 0x%h got 0x%h", expected_addr, dwb_adr_o);
        end
        
        // Provide data and acknowledge
        @(negedge clk_i);
        dwb_dat_i = read_data;
        dwb_ack_i = 1;
        
        // Wait for DUT to deassert strobe with timeout
        timeout_count = 0;
        while (dwb_stb_o !== 0) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Timeout waiting for data access completion");
            end
        end
        
        @(negedge clk_i);
        dwb_ack_i = 0;
        dwb_dat_i = 8'h00;
    endtask
    
    // Task to verify no data bus access
    task verify_no_data_access();
        int timeout_count;
        timeout_count = 0;
        // Check for a few clock cycles that no data access occurs
        repeat (10) begin
            @(negedge clk_i);
            if (dwb_stb_o !== 0) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Unexpected data bus access");
            end
        end
    endtask
    
    // Task to verify next instruction fetch address
    task verify_next_fetch(input [ISIZ-1:0] expected_addr);
        logic [ISIZ-1:0] fetch_addr;
        int timeout_count;
        
        // Wait for next instruction fetch
        wait_for_ifetch(fetch_addr);
        
        if (fetch_addr !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Wrong fetch address, expected 0x%h got 0x%h", expected_addr, fetch_addr);
        end
        
        // Complete the fetch
        @(negedge clk_i);
        iwb_ack_i = 1;
        
        timeout_count = 0;
        while (iwb_stb_o !== 0) begin
            @(negedge clk_i);
            timeout_count++;
            if (timeout_count > 100) begin
                $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Timeout waiting for fetch completion");
            end
        end
        
        @(negedge clk_i);
        iwb_ack_i = 0;
    endtask
    
    // Test: ADD instruction decode
    task test_decode_alu_add();
        $display("Testing ADD instruction decode...");
        reset_dut();
        
        // ADDWF f,d,a - opcode 00 0111 dfff ffff
        instruction = 16'b00_0111_0_0000_0001; // ADDWF 0x01, W
        fetch_instruction(instruction);
        
        // Verify data bus access for operand fetch
        handle_data_read(12'h001, 8'h10);
        
        test_count++;
    endtask
    
    // Test: SUB instruction decode
    task test_decode_alu_sub();
        $display("Testing SUB instruction decode...");
        reset_dut();
        
        // SUBWF f,d,a - opcode 00 0010 dfff ffff
        instruction = 16'b00_0010_1_0000_0010; // SUBWF 0x02, F
        fetch_instruction(instruction);
        
        // Verify data bus access for operand fetch
        handle_data_read(12'h002, 8'h20);
        
        test_count++;
    endtask
    
    // Test: AND instruction decode
    task test_decode_alu_and();
        $display("Testing AND instruction decode...");
        reset_dut();
        
        // ANDWF f,d,a - opcode 00 0101 dfff ffff
        instruction = 16'b00_0101_0_0000_0011; // ANDWF 0x03, W
        fetch_instruction(instruction);
        
        // Verify data bus access for operand fetch
        handle_data_read(12'h003, 8'h30);
        
        test_count++;
    endtask
    
    // Test: XOR instruction decode
    task test_decode_alu_xor();
        $display("Testing XOR instruction decode...");
        reset_dut();
        
        // XORWF f,d,a - opcode 00 0110 dfff ffff
        instruction = 16'b00_0110_1_0000_0100; // XORWF 0x04, F
        fetch_instruction(instruction);
        
        // Verify data bus access for operand fetch
        handle_data_read(12'h004, 8'h40);
        
        test_count++;
    endtask
    
    // Test: Branch instruction decode
    task test_decode_branch();
        $display("Testing BRANCH instruction decode...");
        reset_dut();
        
        // BRA k - opcode 11 001k kkkk kkkk
        instruction = 16'b11_0010_0000_0001; // BRA 0x01
        fetch_instruction(instruction);
        
        // Branch should not access data memory
        verify_no_data_access();
        
        // Should fetch next instruction from branch target
        verify_next_fetch(20'h00001);
        
        test_count++;
    endtask
    
    // Test: CALL instruction decode
    task test_decode_call();
        $display("Testing CALL instruction decode...");
        reset_dut();
        
        // CALL k - opcode 10 0kkk kkkk kkkk
        instruction = 16'b10_0000_0000_0010; // CALL 0x002
        fetch_instruction(instruction);
        
        // CALL should not access data memory for operands
        verify_no_data_access();
        
        // Should fetch from call target
        verify_next_fetch(20'h00002);
        
        test_count++;
    endtask
    
    // Test: MOVLW instruction decode
    task test_decode_movlw();
        $display("Testing MOVLW instruction decode...");
        reset_dut();
        
        // MOVLW k - opcode 10 10kk kkkk kkkk
        instruction = 16'b10_1000_0000_0101; // MOVLW 0x05
        fetch_instruction(instruction);
        
        // MOVLW should not access data memory
        verify_no_data_access();
        
        // Should proceed to next instruction
        verify_next_fetch(20'h00001);
        
        test_count++;
    endtask
    
    // Test: Table operation decode
    task test_decode_table_op();
        $display("Testing TABLE OP instruction decode...");
        reset_dut();
        
        // TBLRD* - opcode 00 0000 0000 1xxx
        instruction = 16'b00_0000_0000_1000; // TBLRD
        fetch_instruction(instruction);
        
        // Table read should access data memory
        handle_data_read(12'h000, 8'h55);
        
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        $display("Starting REQ_INSTRUCTION_DECODE tests...");
        
        test_decode_alu_add();
        test_decode_alu_sub();
        test_decode_alu_and();
        test_decode_alu_xor();
        test_decode_branch();
        test_decode_call();
        test_decode_movlw();
        test_decode_table_op();
        
        $display("PASS: [REQ_INSTRUCTION_DECODE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Test timeout");
    end
    
endmodule
