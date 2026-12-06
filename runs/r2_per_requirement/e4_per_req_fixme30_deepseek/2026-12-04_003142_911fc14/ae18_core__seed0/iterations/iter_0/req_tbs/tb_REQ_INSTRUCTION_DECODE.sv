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
    
    // Task to fetch and execute an instruction
    task fetch_and_execute(input [15:0] instr);
        @(negedge clk_i);
        iwb_dat_i = instr;
        iwb_ack_i = 1;
        @(negedge clk_i);
        iwb_ack_i = 0;
        // Wait for decode phase
        repeat(2) @(negedge clk_i);
    endtask
    
    // Task to check decode behavior for ALU operations
    task check_alu_decode(input [15:0] instr, input string op_name);
        test_count++;
        fetch_and_execute(instr);
        // Verify DUT is still running (no fatal errors)
        if (dut.rFSM !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s decode failed - FSM not in RUN state", op_name);
        end
        // Check that decode registers were updated
        if (dut.rMX_ALU === 4'hF && op_name != "MUL") begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] %s decode - ALU op not set correctly", op_name);
        end
    endtask
    
    // Task to check branch decode
    task check_branch_decode(input [15:0] instr);
        test_count++;
        fetch_and_execute(instr);
        if (dut.rMX_NPC !== 3'o7 && dut.rMX_NPC !== 3'o2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch decode - NPC not set for branch");
        end
    endtask
    
    // Task to check call decode
    task check_call_decode(input [15:0] instr);
        test_count++;
        fetch_and_execute(instr);
        if (dut.rMX_STK !== 2'o2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Call decode - stack push not set");
        end
        if (dut.rMX_SHA !== 2'o2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Call decode - shadow not set");
        end
    endtask
    
    // Task to check MOVLW decode
    task check_movlw_decode(input [15:0] instr);
        test_count++;
        fetch_and_execute(instr);
        if (dut.rMX_SRC !== 2'h3) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decode - source not literal");
        end
        if (dut.rMX_TGT !== 2'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decode - target not WREG");
        end
        if (dut.rMX_DST !== 2'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] MOVLW decode - destination not WREG");
        end
    endtask
    
    // Task to check table operation decode
    task check_table_op_decode(input [15:0] instr, input [3:0] expected_tbl);
        test_count++;
        fetch_and_execute(instr);
        if (dut.rMX_TBL !== expected_tbl) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Table op decode - TBL op mismatch");
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        reset_dut();
        
        // Test ADD instruction (opcode 0x2400 - ADDWF with literal)
        check_alu_decode(16'h2400, "ADD");
        if (dut.rMX_ALU !== 4'h4) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] ADD decode - ALU op not ADD");
        end
        
        // Test SUB instruction (opcode 0x2800 - SUBWF)
        check_alu_decode(16'h2800, "SUB");
        if (dut.rMX_ALU !== 4'h6) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] SUB decode - ALU op not SUB");
        end
        
        // Test AND instruction (opcode 0x3000 - ANDWF)
        check_alu_decode(16'h3000, "AND");
        if (dut.rMX_ALU !== 4'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] AND decode - ALU op not AND");
        end
        
        // Test XOR instruction (opcode 0x3400 - XORWF)
        check_alu_decode(16'h3400, "XOR");
        if (dut.rMX_ALU !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] XOR decode - ALU op not XOR");
        end
        
        // Test branch instruction (opcode 0xE000 - BZ)
        check_branch_decode(16'hE000);
        if (dut.rMX_BCC !== 3'o0) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Branch decode - BCC not BZ");
        end
        
        // Test call instruction (opcode 0x2000 - CALL)
        check_call_decode(16'h2000);
        
        // Test MOVLW instruction (opcode 0x0F00 - MOVLW)
        check_movlw_decode(16'h0F00);
        
        // Test table read (opcode 0x0008 - TBLRD)
        check_table_op_decode(16'h0008, 4'h8);
        
        // Test table read increment (opcode 0x0009 - TBLRD*+)
        check_table_op_decode(16'h0009, 4'h9);
        
        // Test table read decrement (opcode 0x000A - TBLRD*-)
        check_table_op_decode(16'h000A, 4'hA);
        
        // Test table read pre-increment (opcode 0x000B - TBLRD+*)
        check_table_op_decode(16'h000B, 4'hB);
        
        // Test table write (opcode 0x000C - TBLWT)
        check_table_op_decode(16'h000C, 4'hC);
        
        // Test table write increment (opcode 0x000D - TBLWT*+)
        check_table_op_decode(16'h000D, 4'hD);
        
        // Test table write decrement (opcode 0x000E - TBLWT*-)
        check_table_op_decode(16'h000E, 4'hE);
        
        // Test table write pre-increment (opcode 0x000F - TBLWT+*)
        check_table_op_decode(16'h000F, 4'hF);
        
        // Additional checks for decode control signals
        // Check skip conditions
        fetch_and_execute(16'h3C00); // BTFSC
        if (dut.rMX_SKP !== 3'o1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Skip decode - SZ not set");
        end
        
        // Check status flag updates
        fetch_and_execute(16'h2400); // ADDWF
        if (dut.rMX_STA !== 3'o7) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Status update decode - ALL flags not set");
        end
        
        // Check operand selection
        fetch_and_execute(16'h0F00); // MOVLW
        if (dut.rMX_SRC !== 2'h3) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Operand source decode - not literal");
        end
        
        // Check destination selection
        fetch_and_execute(16'h0F00); // MOVLW
        if (dut.rMX_DST !== 2'h2) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Destination decode - not WREG");
        end
        
        // Check next PC selection for return
        fetch_and_execute(16'h0012); // RETURN
        if (dut.rMX_NPC !== 3'o1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Return decode - NPC not RET");
        end
        
        // Check stack operations for return
        if (dut.rMX_STK !== 2'o1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Return decode - stack pop not set");
        end
        
        // Check shadow operations for return
        if (dut.rMX_SHA !== 2'o1) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] Return decode - shadow not set");
        end
        
        // Check BSR operations
        fetch_and_execute(16'h0100); // MOVLB
        if (dut.rMX_BSR !== 2'o3) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] BSR decode - not BSR mode");
        end
        
        // Check FSR operations
        fetch_and_execute(16'h0005); // INDF0
        if (dut.rMX_FSR !== 4'h5) begin
            $fatal(1, "FAIL: [REQ_INSTRUCTION_DECODE] FSR decode - not INDF0");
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
