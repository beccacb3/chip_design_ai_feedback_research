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
    
    // Testbench control
    int test_count = 0;
    logic [15:0] instruction;
    logic [ISIZ-1:0] expected_pc;
    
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
        expected_pc = 0;
        @(negedge clk_i);
        rst_i = 0;
        // Allow DUT to exit reset state
        repeat(4) @(negedge clk_i);
    endtask
    
    // Task to wait for instruction fetch strobe
    task wait_for_fetch_strobe();
        int wait_count = 0;
        @(negedge clk_i);
        while (iwb_stb_o !== 1'b1 && wait_count < 20) begin
            @(negedge clk_i);
            wait_count++;
        end
        if (iwb_stb_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Instruction fetch strobe not asserted");
        end
    endtask
    
    // Task to fetch and execute an instruction
    task fetch_and_execute(input [15:0] instr);
        // Wait for instruction fetch request
        wait_for_fetch_strobe();
        // Provide instruction data
        iwb_dat_i = instr;
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
        // Wait for execution to complete
        repeat(3) @(negedge clk_i);
    endtask
    
    // Task to verify instruction fetch address
    task check_fetch_address(input [ISIZ-1:0] expected_addr, input string op_name);
        if (iwb_adr_o !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s fetch address mismatch - expected %h, got %h", 
                   op_name, expected_addr, iwb_adr_o);
        end
    endtask
    
    // Task to verify data memory write
    task check_data_write(input [DSIZ-1:0] expected_addr, input [7:0] expected_data, input string op_name);
        if (dwb_stb_o !== 1'b1 || dwb_we_o !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s data write strobe/we not asserted", op_name);
        end
        if (dwb_adr_o !== expected_addr) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s data write address mismatch - expected %h, got %h",
                   op_name, expected_addr, dwb_adr_o);
        end
        if (dwb_dat_o !== expected_data) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s data write value mismatch - expected %h, got %h",
                   op_name, expected_data, dwb_dat_o);
        end
    endtask
    
    // Task to verify no data write occurs
    task check_no_data_write(input string op_name);
        if (dwb_stb_o === 1'b1 && dwb_we_o === 1'b1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s unexpected data write", op_name);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_dut();
        
        // Test ADD instruction (ADDWF f,d - 0x2400)
        test_count++;
        expected_pc = 0;
        check_fetch_address(expected_pc, "ADD");
        fetch_and_execute(16'h2400);
        // Verify no data write for ADD (should be register operation)
        check_no_data_write("ADD");
        expected_pc = expected_pc + 1;
        
        // Test SUB instruction (SUBWF f,d - 0x2800)
        test_count++;
        check_fetch_address(expected_pc, "SUB");
        fetch_and_execute(16'h2800);
        check_no_data_write("SUB");
        expected_pc = expected_pc + 1;
        
        // Test AND instruction (ANDWF f,d - 0x3000)
        test_count++;
        check_fetch_address(expected_pc, "AND");
        fetch_and_execute(16'h3000);
        check_no_data_write("AND");
        expected_pc = expected_pc + 1;
        
        // Test XOR instruction (XORWF f,d - 0x3400)
        test_count++;
        check_fetch_address(expected_pc, "XOR");
        fetch_and_execute(16'h3400);
        check_no_data_write("XOR");
        expected_pc = expected_pc + 1;
        
        // Test branch instruction (BZ - 0xE000)
        test_count++;
        check_fetch_address(expected_pc, "BZ");
        fetch_and_execute(16'hE000);
        check_no_data_write("BZ");
        // Branch should not increment PC normally (depends on Z flag)
        // For decode verification, just check fetch occurred
        expected_pc = expected_pc + 1;
        
        // Test call instruction (CALL - 0x2000)
        test_count++;
        check_fetch_address(expected_pc, "CALL");
        fetch_and_execute(16'h2000);
        check_no_data_write("CALL");
        expected_pc = expected_pc + 1;
        
        // Test MOVLW instruction (MOVLW k - 0x0F00)
        test_count++;
        check_fetch_address(expected_pc, "MOVLW");
        fetch_and_execute(16'h0F00);
        check_no_data_write("MOVLW");
        expected_pc = expected_pc + 1;
        
        // Test table read operations
        // TBLRD (0x0008)
        test_count++;
        check_fetch_address(expected_pc, "TBLRD");
        fetch_and_execute(16'h0008);
        check_no_data_write("TBLRD");
        expected_pc = expected_pc + 1;
        
        // TBLRD*+ (0x0009)
        test_count++;
        check_fetch_address(expected_pc, "TBLRD*+");
        fetch_and_execute(16'h0009);
        check_no_data_write("TBLRD*+");
        expected_pc = expected_pc + 1;
        
        // TBLRD*- (0x000A)
        test_count++;
        check_fetch_address(expected_pc, "TBLRD*-");
        fetch_and_execute(16'h000A);
        check_no_data_write("TBLRD*-");
        expected_pc = expected_pc + 1;
        
        // TBLRD+* (0x000B)
        test_count++;
        check_fetch_address(expected_pc, "TBLRD+*");
        fetch_and_execute(16'h000B);
        check_no_data_write("TBLRD+*");
        expected_pc = expected_pc + 1;
        
        // TBLWT (0x000C)
        test_count++;
        check_fetch_address(expected_pc, "TBLWT");
        fetch_and_execute(16'h000C);
        check_no_data_write("TBLWT");
        expected_pc = expected_pc + 1;
        
        // TBLWT*+ (0x000D)
        test_count++;
        check_fetch_address(expected_pc, "TBLWT*+");
        fetch_and_execute(16'h000D);
        check_no_data_write("TBLWT*+");
        expected_pc = expected_pc + 1;
        
        // TBLWT*- (0x000E)
        test_count++;
        check_fetch_address(expected_pc, "TBLWT*-");
        fetch_and_execute(16'h000E);
        check_no_data_write("TBLWT*-");
        expected_pc = expected_pc + 1;
        
        // TBLWT+* (0x000F)
        test_count++;
        check_fetch_address(expected_pc, "TBLWT+*");
        fetch_and_execute(16'h000F);
        check_no_data_write("TBLWT+*");
        expected_pc = expected_pc + 1;
        
        // Test BTFSC (skip if clear - 0x3C00)
        test_count++;
        check_fetch_address(expected_pc, "BTFSC");
        fetch_and_execute(16'h3C00);
        check_no_data_write("BTFSC");
        expected_pc = expected_pc + 1;
        
        // Test RETURN instruction (0x0012)
        test_count++;
        check_fetch_address(expected_pc, "RETURN");
        fetch_and_execute(16'h0012);
        check_no_data_write("RETURN");
        expected_pc = expected_pc + 1;
        
        // Test MOVLB instruction (0x0100)
        test_count++;
        check_fetch_address(expected_pc, "MOVLB");
        fetch_and_execute(16'h0100);
        check_no_data_write("MOVLB");
        expected_pc = expected_pc + 1;
        
        // Test INDF0 access (0x0005)
        test_count++;
        check_fetch_address(expected_pc, "INDF0");
        fetch_and_execute(16'h0005);
        check_no_data_write("INDF0");
        expected_pc = expected_pc + 1;
        
        // Verify all instruction fetches were performed correctly
        if (test_count < 20) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Not all decode scenarios were tested");
        end
        
        $display("PASS: [REQ_INSTRUCTION_DECODE]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #10000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Simulation timeout");
    end
    
endmodule
