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
    
    // Clock generation
    always #5 clk_i = ~clk_i;
    
    // Task to reset DUT
    task reset_dut;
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
    
    // Task to fetch and execute an instruction, waiting for decode phase
    task fetch_execute(input [15:0] instruction);
        // Provide instruction
        iwb_dat_i = instruction;
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
        // Wait for decode phase to complete (fetch + decode + execute)
        // The decode phase typically completes within 5-6 cycles
        repeat(6) @(negedge clk_i);
    endtask
    
    // Task to check decode behavior for ADD instruction
    task check_decode_alu_add;
        $display("Checking ADD instruction decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_0001); // ADD WREG, 1
        // Check that DUT is still running (no fatal errors)
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD instruction did not stay in RUN state");
        end
        // Check ALU operation is ADD
        if (dut.rMXALU !== 4'h4) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD instruction did not set ALU op to ADD");
        end
        // Check source is WREG
        if (dut.rMXSRC !== 2'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD instruction did not set source to WREG");
        end
        // Check destination is WREG
        if (dut.rMXDST !== 2'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD instruction did not set destination to WREG");
        end
        // Check status flags update
        if (dut.rMXSTA !== 3'o7) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD instruction did not set status flags to ALL");
        end
        test_count++;
    endtask
    
    // Task to check decode behavior for SUB instruction
    task check_decode_alu_sub;
        $display("Checking SUB instruction decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_0010); // SUB WREG, 2
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB instruction did not stay in RUN state");
        end
        if (dut.rMXALU !== 4'h6) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB instruction did not set ALU op to SUB");
        end
        if (dut.rMXSRC !== 2'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB instruction did not set source to WREG");
        end
        if (dut.rMXDST !== 2'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB instruction did not set destination to WREG");
        end
        if (dut.rMXSTA !== 3'o7) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB instruction did not set status flags to ALL");
        end
        test_count++;
    endtask
    
    // Task to check decode behavior for AND instruction
    task check_decode_alu_and;
        $display("Checking AND instruction decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_0011); // AND WREG, 3
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND instruction did not stay in RUN state");
        end
        if (dut.rMXALU !== 4'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND instruction did not set ALU op to AND");
        end
        if (dut.rMXSRC !== 2'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND instruction did not set source to WREG");
        end
        if (dut.rMXDST !== 2'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND instruction did not set destination to WREG");
        end
        if (dut.rMXSTA !== 3'o2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND instruction did not set status flags to ZN");
        end
        test_count++;
    endtask
    
    // Task to check decode behavior for XOR instruction
    task check_decode_alu_xor;
        $display("Checking XOR instruction decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_0100); // XOR WREG, 4
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR instruction did not stay in RUN state");
        end
        if (dut.rMXALU !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR instruction did not set ALU op to XOR");
        end
        if (dut.rMXSRC !== 2'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR instruction did not set source to WREG");
        end
        if (dut.rMXDST !== 2'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR instruction did not set destination to WREG");
        end
        if (dut.rMXSTA !== 3'o2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR instruction did not set status flags to ZN");
        end
        test_count++;
    endtask
    
    // Task to check decode behavior for branch instruction
    task check_decode_branch;
        $display("Checking branch instruction decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_0101); // BRA label
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch instruction did not stay in RUN state");
        end
        // Check next PC selection is BCC
        if (dut.rMXNPC !== 3'o7) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch instruction did not set next PC to BCC");
        end
        // Check branch condition is set
        if (dut.rMXBCC !== 3'o0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch instruction did not set branch condition");
        end
        test_count++;
    endtask
    
    // Task to check decode behavior for call instruction
    task check_decode_call;
        $display("Checking CALL instruction decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_0110); // CALL label
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] CALL instruction did not stay in RUN state");
        end
        // Check stack operation is PUSH
        if (dut.rMXSTK !== 2'o2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] CALL instruction did not set stack to PUSH");
        end
        // Check shadow is CALL
        if (dut.rMXSHA !== 2'o2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] CALL instruction did not set shadow to CALL");
        end
        // Check next PC is FAR
        if (dut.rMXNPC !== 3'o3) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] CALL instruction did not set next PC to FAR");
        end
        test_count++;
    endtask
    
    // Task to check decode behavior for MOVLW instruction
    task check_decode_movlw;
        $display("Checking MOVLW instruction decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_0111); // MOVLW 7
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW instruction did not stay in RUN state");
        end
        // Check source is literal
        if (dut.rMXSRC !== 2'h3) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW instruction did not set source to LIT");
        end
        // Check destination is WREG
        if (dut.rMXDST !== 2'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW instruction did not set destination to WREG");
        end
        // Check ALU operation is MOV
        if (dut.rMXALU !== 4'hC) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW instruction did not set ALU op to MOV");
        end
        test_count++;
    endtask
    
    // Task to check decode behavior for table operation
    task check_decode_table_op;
        $display("Checking table operation decode...");
        reset_dut();
        fetch_execute(16'b0000_0000_0000_1000); // TBLRD
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Table operation did not stay in RUN state");
        end
        // Check table operation is RD
        if (dut.rMXTBL !== 4'h8) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Table operation did not set table op to RD");
        end
        test_count++;
    endtask
    
    // Main test sequence
    initial begin
        clk_i = 0;
        rst_i = 1;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        
        // Wait for reset
        #20;
        rst_i = 0;
        #10;
        
        // Run all decode checks
        check_decode_alu_add();
        check_decode_alu_sub();
        check_decode_alu_and();
        check_decode_alu_xor();
        check_decode_branch();
        check_decode_call();
        check_decode_movlw();
        check_decode_table_op();
        
        // All tests passed
        $display("PASS: [REQ_INSTRUCTION_DECODE]");
        $finish;
    end
    
    // Watchdog for simulation timeout
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Simulation timeout");
    end
    
endmodule
