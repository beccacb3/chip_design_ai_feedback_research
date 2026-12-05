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
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        @(negedge clk_i);
        rst_i = 0;
        @(negedge clk_i);
    endtask
    
    // Task to fetch an instruction
    task fetch_instruction(input [15:0] instr);
        @(negedge clk_i);
        iwb_dat_i = instr;
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
    endtask
    
    // Task to wait for instruction fetch phase
    task wait_for_fetch();
        // Wait for iwb_stb_o to assert
        wait(iwb_stb_o == 1);
        // Wait for ack
        wait(iwb_ack_i == 1);
        @(negedge clk_i);
    endtask
    
    // Task to check decode phase (Q1 state)
    task check_decode_phase();
        // Wait for Q1 phase - check that iwb_stb_o is deasserted
        wait(iwb_stb_o == 0);
        @(negedge clk_i);
    endtask
    
    // Test: ADD instruction decode
    task test_decode_alu_add();
        $display("Testing ADD instruction decode...");
        reset_dut();
        
        // ADDWF f,d,a - opcode 00 0111 dfff ffff
        instruction = 16'b00_0111_0_0000_0001; // ADDWF 0x01, W
        fetch_instruction(instruction);
        
        // Wait for decode phase
        wait_for_fetch();
        check_decode_phase();
        
        // Check that DUT is in RUN state and processing
        if (dwb_stb_o !== 0 && iwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD decode - unexpected bus activity");
        end
        
        // Verify data bus access for operand fetch
        wait(dwb_stb_o == 1);
        if (dwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD decode - should be read operation");
        end
        if (dwb_adr_o !== 12'h001) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD decode - wrong address, expected 0x001 got 0x%h", dwb_adr_o);
        end
        
        // Complete the memory access
        @(negedge clk_i);
        dwb_ack_i = 1;
        dwb_dat_i = 8'h10;
        @(negedge clk_i);
        dwb_ack_i = 0;
        
        test_count++;
    endtask
    
    // Test: SUB instruction decode
    task test_decode_alu_sub();
        $display("Testing SUB instruction decode...");
        reset_dut();
        
        // SUBWF f,d,a - opcode 00 0010 dfff ffff
        instruction = 16'b00_0010_1_0000_0010; // SUBWF 0x02, F
        fetch_instruction(instruction);
        
        wait_for_fetch();
        check_decode_phase();
        
        // Verify data bus access for operand fetch
        wait(dwb_stb_o == 1);
        if (dwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB decode - should be read operation");
        end
        if (dwb_adr_o !== 12'h002) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB decode - wrong address, expected 0x002 got 0x%h", dwb_adr_o);
        end
        
        @(negedge clk_i);
        dwb_ack_i = 1;
        dwb_dat_i = 8'h20;
        @(negedge clk_i);
        dwb_ack_i = 0;
        
        test_count++;
    endtask
    
    // Test: AND instruction decode
    task test_decode_alu_and();
        $display("Testing AND instruction decode...");
        reset_dut();
        
        // ANDWF f,d,a - opcode 00 0101 dfff ffff
        instruction = 16'b00_0101_0_0000_0011; // ANDWF 0x03, W
        fetch_instruction(instruction);
        
        wait_for_fetch();
        check_decode_phase();
        
        wait(dwb_stb_o == 1);
        if (dwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND decode - should be read operation");
        end
        if (dwb_adr_o !== 12'h003) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND decode - wrong address, expected 0x003 got 0x%h", dwb_adr_o);
        end
        
        @(negedge clk_i);
        dwb_ack_i = 1;
        dwb_dat_i = 8'h30;
        @(negedge clk_i);
        dwb_ack_i = 0;
        
        test_count++;
    endtask
    
    // Test: XOR instruction decode
    task test_decode_alu_xor();
        $display("Testing XOR instruction decode...");
        reset_dut();
        
        // XORWF f,d,a - opcode 00 0110 dfff ffff
        instruction = 16'b00_0110_1_0000_0100; // XORWF 0x04, F
        fetch_instruction(instruction);
        
        wait_for_fetch();
        check_decode_phase();
        
        wait(dwb_stb_o == 1);
        if (dwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR decode - should be read operation");
        end
        if (dwb_adr_o !== 12'h004) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR decode - wrong address, expected 0x004 got 0x%h", dwb_adr_o);
        end
        
        @(negedge clk_i);
        dwb_ack_i = 1;
        dwb_dat_i = 8'h40;
        @(negedge clk_i);
        dwb_ack_i = 0;
        
        test_count++;
    endtask
    
    // Test: Branch instruction decode
    task test_decode_branch();
        $display("Testing BRANCH instruction decode...");
        reset_dut();
        
        // BRA k - opcode 11 001k kkkk kkkk
        instruction = 16'b11_0010_0000_0001; // BRA 0x01
        fetch_instruction(instruction);
        
        wait_for_fetch();
        check_decode_phase();
        
        // Branch should not access data memory
        #20;
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] BRANCH decode - unexpected data bus access");
        end
        
        // Should fetch next instruction from branch target
        wait(iwb_stb_o == 1);
        if (iwb_adr_o !== 20'h00001) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] BRANCH decode - wrong target address, expected 0x00001 got 0x%h", iwb_adr_o);
        end
        
        test_count++;
    endtask
    
    // Test: CALL instruction decode
    task test_decode_call();
        $display("Testing CALL instruction decode...");
        reset_dut();
        
        // CALL k - opcode 10 0kkk kkkk kkkk
        instruction = 16'b10_0000_0000_0010; // CALL 0x002
        fetch_instruction(instruction);
        
        wait_for_fetch();
        check_decode_phase();
        
        // CALL should not access data memory for operands
        #20;
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] CALL decode - unexpected data bus access");
        end
        
        // Should fetch from call target
        wait(iwb_stb_o == 1);
        if (iwb_adr_o !== 20'h00002) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] CALL decode - wrong target address, expected 0x00002 got 0x%h", iwb_adr_o);
        end
        
        test_count++;
    endtask
    
    // Test: MOVLW instruction decode
    task test_decode_movlw();
        $display("Testing MOVLW instruction decode...");
        reset_dut();
        
        // MOVLW k - opcode 10 10kk kkkk kkkk
        instruction = 16'b10_1000_0000_0101; // MOVLW 0x05
        fetch_instruction(instruction);
        
        wait_for_fetch();
        check_decode_phase();
        
        // MOVLW should not access data memory
        #20;
        if (dwb_stb_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decode - unexpected data bus access");
        end
        
        // Should proceed to next instruction
        wait(iwb_stb_o == 1);
        if (iwb_adr_o !== 20'h00001) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decode - wrong next address, expected 0x00001 got 0x%h", iwb_adr_o);
        end
        
        test_count++;
    endtask
    
    // Test: Table operation decode
    task test_decode_table_op();
        $display("Testing TABLE OP instruction decode...");
        reset_dut();
        
        // TBLRD* - opcode 00 0000 0000 1xxx
        instruction = 16'b00_0000_0000_1000; // TBLRD
        fetch_instruction(instruction);
        
        wait_for_fetch();
        check_decode_phase();
        
        // Table read should access data memory
        wait(dwb_stb_o == 1);
        if (dwb_we_o !== 0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] TABLE OP decode - should be read operation");
        end
        
        @(negedge clk_i);
        dwb_ack_i = 1;
        dwb_dat_i = 8'h55;
        @(negedge clk_i);
        dwb_ack_i = 0;
        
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
        #100000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Test timeout");
    end
    
endmodule
