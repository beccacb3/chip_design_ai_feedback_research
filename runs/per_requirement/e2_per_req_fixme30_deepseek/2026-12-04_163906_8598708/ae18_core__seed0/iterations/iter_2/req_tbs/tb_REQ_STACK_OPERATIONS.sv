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

    // Testbench control
    logic [15:0] instr_mem [0:2**ISIZ-1];
    logic [7:0] data_mem [0:2**DSIZ-1];
    logic [15:0] expected_tos;
    logic [7:0] expected_stkptr;
    logic [15:0] expected_pc;
    logic [7:0] expected_status;

    // Stack addresses
    localparam logic [15:0] aSTKPTR = 16'hFFFC;
    localparam logic [15:0] aTOSL = 16'hFFFD;
    localparam logic [15:0] aTOSH = 16'hFFFE;
    localparam logic [15:0] aTOSU = 16'hFFFF;
    localparam logic [15:0] aSTATUS = 16'hFFD8;

    // Status bits
    localparam logic [7:0] STATUS_STKOVF = 8'h20;
    localparam logic [7:0] STATUS_STKUNF = 8'h40;

    // Clock generation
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

    // Memory interface simulation
    always @(posedge clk_i) begin
        // Instruction bus
        if (iwb_stb_o && !iwb_we_o) begin
            iwb_ack_i <= 1'b1;
            iwb_dat_i <= instr_mem[iwb_adr_o];
        end else if (iwb_stb_o && iwb_we_o) begin
            iwb_ack_i <= 1'b1;
        end else begin
            iwb_ack_i <= 1'b0;
        end

        // Data bus
        if (dwb_stb_o && !dwb_we_o) begin
            dwb_ack_i <= 1'b1;
            dwb_dat_i <= data_mem[dwb_adr_o];
        end else if (dwb_stb_o && dwb_we_o) begin
            dwb_ack_i <= 1'b1;
            data_mem[dwb_adr_o] <= dwb_dat_o;
        end else begin
            dwb_ack_i <= 1'b0;
        end
    end

    // Helper task: reset DUT
    task reset_dut();
        begin
            rst_i = 1'b1;
            clk_i = 0;
            int_i = 2'b00;
            inte_i = 2'b00;
            iwb_dat_i = 16'h0000;
            iwb_ack_i = 1'b0;
            dwb_dat_i = 8'h00;
            dwb_ack_i = 1'b0;
            repeat (4) @(posedge clk_i);
            rst_i = 1'b0;
            @(posedge clk_i);
            // Initialize expected state
            expected_stkptr = 8'h00;
            expected_tos = 16'h0000;
            expected_pc = 16'h0000;
            expected_status = 8'h00;
            // Clear memories
            foreach (instr_mem[i]) instr_mem[i] = 16'h0000;
            foreach (data_mem[i]) data_mem[i] = 8'h00;
        end
    endtask

    // Helper task: load instruction
    task load_instr(input [ISIZ-1:0] addr, input [15:0] instr);
        begin
            instr_mem[addr] = instr;
        end
    endtask

    // Helper task: write data memory
    task write_data(input [DSIZ-1:0] addr, input [7:0] data);
        begin
            data_mem[addr] = data;
        end
    endtask

    // Helper task: read data memory
    task read_data(input [DSIZ-1:0] addr, output [7:0] data);
        begin
            data = data_mem[addr];
        end
    endtask

    // Helper task: execute N instructions
    task run_cycles(input int cycles);
        begin
            repeat (cycles) @(posedge clk_i);
        end
    endtask

    // Helper task: check data memory value
    task check_data(input [DSIZ-1:0] addr, input [7:0] expected, input string msg);
        logic [7:0] actual;
        begin
            read_data(addr, actual);
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: addr=%h expected=%h actual=%h", msg, addr, expected, actual);
            end
        end
    endtask

    // Helper task: check STKPTR
    task check_stkptr(input [7:0] expected, input string msg);
        logic [7:0] actual;
        begin
            read_data(aSTKPTR[DSIZ-1:0], actual);
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: expected=%h actual=%h", msg, expected, actual);
            end
        end
    endtask

    // Helper task: check TOS
    task check_tos(input [15:0] expected, input string msg);
        logic [7:0] tosl, tosh, tosu;
        logic [15:0] actual;
        begin
            read_data(aTOSL[DSIZ-1:0], tosl);
            read_data(aTOSH[DSIZ-1:0], tosh);
            read_data(aTOSU[DSIZ-1:0], tosu);
            actual = {tosu, tosh, tosl};
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: expected=%h actual=%h", msg, expected, actual);
            end
        end
    endtask

    // Test 1: stack_push - CALL instruction pushes return address
    task test_stack_push();
        begin
            $display("  Testing stack_push...");
            reset_dut();
            // Load CALL instruction at address 0x0000, target 0x0100
            // CALL encoding: 11 1kkk kkkk kkkk (k = 11-bit address)
            load_instr(20'h00000, 16'hE100); // CALL 0x0100
            load_instr(20'h00001, 16'h0000); // second word
            load_instr(20'h00100, 16'h0000); // NOP at target
            // Execute with more cycles for pipeline
            run_cycles(30);
            // After CALL, STKPTR should be 1, TOS should be 0x0002
            check_stkptr(8'h01, "CALL should increment STKPTR to 1");
            check_tos(16'h0002, "CALL should push return address 0x0002");
            // Check PC is at 0x0100
            run_cycles(5);
            if (iwb_adr_o !== 20'h00100) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] CALL should jump to 0x0100, PC=%h", iwb_adr_o);
            end
        end
    endtask

    // Test 2: stack_pop - RETURN instruction pops return address
    task test_stack_pop();
        begin
            $display("  Testing stack_pop...");
            reset_dut();
            // Setup: manually set STKPTR=1 and TOS=0x0005
            write_data(aSTKPTR[DSIZ-1:0], 8'h01);
            write_data(aTOSL[DSIZ-1:0], 8'h05);
            write_data(aTOSH[DSIZ-1:0], 8'h00);
            write_data(aTOSU[DSIZ-1:0], 8'h00);
            expected_stkptr = 8'h01;
            expected_tos = 16'h0005;
            // Load RETURN at address 0x0000
            // RETURN encoding: 0000 0000 0001 0010
            load_instr(20'h00000, 16'h0012); // RETURN
            // Execute with more cycles
            run_cycles(30);
            // After RETURN, STKPTR should be 0
            check_stkptr(8'h00, "RETURN should decrement STKPTR to 0");
            // PC should be 0x0005
            run_cycles(5);
            if (iwb_adr_o !== 20'h00005) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] RETURN should jump to 0x0005, PC=%h", iwb_adr_o);
            end
        end
    endtask

    // Test 3: stack_write_stkptr - Direct write to STKPTR
    task test_stack_write_stkptr();
        begin
            $display("  Testing stack_write_stkptr...");
            reset_dut();
            // Write 0x05 to STKPTR via MOVWF
            // MOVLW encoding: 0000 11xx xxxx xxxx
            load_instr(20'h00000, 16'h0C05); // MOVLW 0x05
            // MOVWF encoding: 0000 0010 0fff ffff
            load_instr(20'h00001, 16'h00FC); // MOVWF STKPTR
            // Execute with more cycles
            run_cycles(30);
            check_stkptr(8'h05, "Direct write to STKPTR should set to 0x05");
        end
    endtask

    // Test 4: stack_write_tos - Direct write to TOS registers
    task test_stack_write_tos();
        begin
            $display("  Testing stack_write_tos...");
            reset_dut();
            // Write 0x1234 to TOS via MOVWF to TOSL, TOSH, TOSU
            load_instr(20'h00000, 16'h0C34); // MOVLW 0x34
            load_instr(20'h00001, 16'h00FD); // MOVWF TOSL
            load_instr(20'h00002, 16'h0C12); // MOVLW 0x12
            load_instr(20'h00003, 16'h00FE); // MOVWF TOSH
            load_instr(20'h00004, 16'h0C00); // MOVLW 0x00
            load_instr(20'h00005, 16'h00FF); // MOVWF TOSU
            // Execute with more cycles
            run_cycles(50);
            check_tos(16'h1234, "Direct write to TOS should set to 0x1234");
        end
    endtask

    // Test 5: stack_overflow - More pushes than stack depth
    task test_stack_overflow();
        logic [7:0] status_val;
        begin
            $display("  Testing stack_overflow...");
            reset_dut();
            // Stack depth is 32 (STKPTR is 5 bits)
            // Perform 33 CALLs without returns
            for (int i = 0; i < 33; i++) begin
                load_instr(20'(i*2), 16'hE000 | (16'(i+1) << 4)); // CALL to next address
                load_instr(20'(i*2+1), 16'h0000);
            end
            // Execute enough cycles
            run_cycles(500);
            // After 32 pushes, STKPTR should be 0x1F and overflow flag set
            check_stkptr(8'h1F, "STKPTR should be 0x1F after 32 pushes");
            // Check overflow flag in STATUS
            read_data(aSTATUS[DSIZ-1:0], status_val);
            if (!(status_val & STATUS_STKOVF)) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack overflow flag should be set");
            end
        end
    endtask

    // Test 6: stack_underflow - More pops than stack depth
    task test_stack_underflow();
        logic [7:0] status_val;
        begin
            $display("  Testing stack_underflow...");
            reset_dut();
            // Set STKPTR to 0 and perform RETURN
            write_data(aSTKPTR[DSIZ-1:0], 8'h00);
            load_instr(20'h00000, 16'h0012); // RETURN
            // Execute with more cycles
            run_cycles(30);
            // Underflow flag should be set
            read_data(aSTATUS[DSIZ-1:0], status_val);
            if (!(status_val & STATUS_STKUNF)) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack underflow flag should be set");
            end
            // STKPTR should remain 0
            check_stkptr(8'h00, "STKPTR should remain 0 on underflow");
        end
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;

        // Initialize memories
        foreach (instr_mem[i]) instr_mem[i] = 16'h0000;
        foreach (data_mem[i]) data_mem[i] = 8'h00;

        // Run tests
        test_stack_push();
        test_stack_pop();
        test_stack_write_stkptr();
        test_stack_write_tos();
        test_stack_overflow();
        test_stack_underflow();

        $display("PASS: [REQ_STACK_OPERATIONS]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #200000;
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Testbench timeout");
    end

endmodule
