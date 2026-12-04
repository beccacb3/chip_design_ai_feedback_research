`timescale 1ns/1ps

module tb_REQ_STACK_OPERATIONS;
    // DUT parameters
    parameter ISIZ = 20;
    parameter DSIZ = 12;
    parameter WSIZ = 16;
    
    // DUT signals
    logic wb_clk_o, wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o, iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o, dwb_we_o;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic clk_i, rst_i;
    
    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;
    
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
    integer test_num = 0;
    logic [15:0] expected_tos;
    logic [7:0] expected_stkptr;
    logic expected_overflow, expected_underflow;
    
    // Memory models
    logic [15:0] iwb_mem [0:2**ISIZ-1];
    logic [7:0] dwb_mem [0:2**DSIZ-1];
    
    // Initialize memory
    initial begin
        for (int i = 0; i < 2**ISIZ; i++) iwb_mem[i] = 16'h0000;
        for (int i = 0; i < 2**DSIZ; i++) dwb_mem[i] = 8'h00;
    end
    
    // Instruction memory access
    always @(posedge clk_i) begin
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_dat_i <= iwb_mem[iwb_adr_o];
            iwb_ack_i <= 1;
        end else begin
            iwb_ack_i <= 0;
        end
    end
    
    // Data memory access
    always @(posedge clk_i) begin
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                dwb_mem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                dwb_dat_i <= dwb_mem[dwb_adr_o];
            end
            dwb_ack_i <= 1;
        end else begin
            dwb_ack_i <= 0;
        end
    end
    
    // Task to write instruction memory
    task write_instruction(input [ISIZ-1:0] addr, input [15:0] data);
        iwb_mem[addr] = data;
    endtask
    
    // Task to write data memory
    task write_data(input [DSIZ-1:0] addr, input [7:0] data);
        dwb_mem[addr] = data;
    endtask
    
    // Task to read data memory
    task read_data(input [DSIZ-1:0] addr, output [7:0] data);
        data = dwb_mem[addr];
    endtask
    
    // Task to reset DUT
    task reset_dut();
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        repeat (4) @(posedge clk_i);
        rst_i = 0;
        repeat (2) @(posedge clk_i);
    endtask
    
    // Task to execute one instruction
    task execute_instruction(input [15:0] instr);
        write_instruction(0, instr);
        // Wait for instruction fetch and execution
        repeat (10) @(posedge clk_i);
    endtask
    
    // Task to write WREG via MOVLW instruction
    task write_wreg(input [7:0] value);
        // MOVLW value (opcode 0x3000 | value)
        execute_instruction(16'h3000 | value);
    endtask
    
    // Task to write a data memory location via MOVWF
    task write_dut_data(input [DSIZ-1:0] addr, input [7:0] value);
        write_wreg(value);
        // MOVWF addr (opcode 0x0080 | addr)
        execute_instruction(16'h0080 | addr);
    endtask
    
    // Task to check stack pointer
    task check_stkptr(input [7:0] expected, input string msg);
        logic [7:0] actual;
        read_data(8'hFC, actual); // aSTKPTR = 16'hFFFC
        if (actual !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: STKPTR mismatch. Expected %02h, got %02h", msg, expected, actual);
        end
    endtask
    
    // Task to check TOS registers
    task check_tos(input [15:0] expected, input string msg);
        logic [7:0] tosl, tosh, tosu;
        read_data(8'hFD, tosl); // aTOSL
        read_data(8'hFE, tosh); // aTOSH
        read_data(8'hFF, tosu); // aTOSU
        if ({tosu, tosh, tosl} !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: TOS mismatch. Expected %06h, got %06h", msg, expected, {tosu, tosh, tosl});
        end
    endtask
    
    // Task to check overflow flag
    task check_overflow(input logic expected, input string msg);
        logic [7:0] status;
        read_data(8'hD8, status); // aSTATUS
        if (status[4] !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: Overflow flag mismatch. Expected %b, got %b", msg, expected, status[4]);
        end
    endtask
    
    // Task to check underflow flag
    task check_underflow(input logic expected, input string msg);
        logic [7:0] status;
        read_data(8'hD8, status); // aSTATUS
        if (status[5] !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: Underflow flag mismatch. Expected %b, got %b", msg, expected, status[5]);
        end
    endtask
    
    // Test: stack_push
    task test_stack_push();
        $display("Testing stack_push...");
        reset_dut();
        
        // Initialize stack pointer to 0 via DUT operation
        write_dut_data(8'hFC, 8'h00);
        // Initialize TOS via DUT operations
        write_dut_data(8'hFD, 8'h00);
        write_dut_data(8'hFE, 8'h00);
        write_dut_data(8'hFF, 8'h00);
        
        // Execute CALL instruction (opcode 0x2000 with address)
        execute_instruction(16'h2000);
        
        // Check stack pointer incremented to 1
        check_stkptr(8'h01, "stack_push");
        // Check TOS contains return address (should be 1)
        check_tos(16'h0001, "stack_push");
        
        test_num++;
    endtask
    
    // Test: stack_pop
    task test_stack_pop();
        $display("Testing stack_pop...");
        reset_dut();
        
        // Initialize stack pointer to 1 via DUT operation
        write_dut_data(8'hFC, 8'h01);
        // Initialize TOS with return address via DUT operations
        write_dut_data(8'hFD, 8'h34);
        write_dut_data(8'hFE, 8'h12);
        write_dut_data(8'hFF, 8'h00);
        
        // Execute RETURN instruction (opcode 0x0004)
        execute_instruction(16'h0004);
        
        // Check stack pointer decremented to 0
        check_stkptr(8'h00, "stack_pop");
        
        test_num++;
    endtask
    
    // Test: stack_write_stkptr
    task test_stack_write_stkptr();
        $display("Testing stack_write_stkptr...");
        reset_dut();
        
        // Write STKPTR directly via MOVWF instruction
        write_dut_data(8'hFC, 8'h00);
        
        // Check STKPTR was written
        check_stkptr(8'h00, "stack_write_stkptr");
        
        // Write a non-zero value
        write_dut_data(8'hFC, 8'h05);
        check_stkptr(8'h05, "stack_write_stkptr");
        
        test_num++;
    endtask
    
    // Test: stack_write_tos
    task test_stack_write_tos();
        $display("Testing stack_write_tos...");
        reset_dut();
        
        // Write TOSL directly
        write_dut_data(8'hFD, 8'h34);
        check_tos(16'h000034, "stack_write_tos");
        
        // Write TOSH directly
        write_dut_data(8'hFE, 8'h12);
        check_tos(16'h001234, "stack_write_tos");
        
        // Write TOSU directly
        write_dut_data(8'hFF, 8'h00);
        check_tos(16'h001234, "stack_write_tos");
        
        test_num++;
    endtask
    
    // Test: stack_overflow
    task test_stack_overflow();
        $display("Testing stack_overflow...");
        reset_dut();
        
        // Set stack pointer to max (0xFF) via DUT operation
        write_dut_data(8'hFC, 8'hFF);
        
        // Execute CALL to cause overflow
        execute_instruction(16'h2000);
        
        // Check overflow flag set
        check_overflow(1'b1, "stack_overflow");
        // Check stack pointer wrapped to 0
        check_stkptr(8'h00, "stack_overflow");
        
        test_num++;
    endtask
    
    // Test: stack_underflow
    task test_stack_underflow();
        $display("Testing stack_underflow...");
        reset_dut();
        
        // Set stack pointer to 0 via DUT operation
        write_dut_data(8'hFC, 8'h00);
        
        // Execute RETURN to cause underflow
        execute_instruction(16'h0004);
        
        // Check underflow flag set
        check_underflow(1'b1, "stack_underflow");
        // Check stack pointer wrapped to 0xFF
        check_stkptr(8'hFF, "stack_underflow");
        
        test_num++;
    endtask
    
    // Main test sequence
    initial begin
        // Initialize inputs
        rst_i = 0;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 0;
        
        // Run tests
        test_stack_push();
        test_stack_pop();
        test_stack_write_stkptr();
        test_stack_write_tos();
        test_stack_overflow();
        test_stack_underflow();
        
        // All tests passed
        $display("PASS: [REQ_STACK_OPERATIONS]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Testbench timeout");
    end
    
endmodule
