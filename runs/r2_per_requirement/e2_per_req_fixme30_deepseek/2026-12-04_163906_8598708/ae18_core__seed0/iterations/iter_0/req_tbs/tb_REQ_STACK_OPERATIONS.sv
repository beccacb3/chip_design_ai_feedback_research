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
    logic [15:0] expected_wreg;
    logic [7:0] expected_status;
    logic [7:0] expected_fsr0l, expected_fsr0h;
    logic [7:0] expected_fsr1l, expected_fsr1h;
    logic [7:0] expected_fsr2l, expected_fsr2h;
    logic [7:0] expected_bsr;
    logic [7:0] expected_prodl, expected_prodh;
    logic [7:0] expected_tablat;
    logic [7:0] expected_tblptrl, expected_tblptrh, expected_tblptru;
    logic [7:0] expected_pclath, expected_pclatu;
    logic [7:0] expected_wdtcon;
    logic [7:0] expected_prng;

    // Instruction opcodes (simplified for stack operations)
    // Using actual opcodes from ae18 core (PIC-like)
    // CALL: 0xE0 | (addr[10:0] << 4)  (2-word instruction)
    // RETURN: 0x0012
    // RETFIE: 0x0013
    // MOVWF: 0x0080 | (addr & 0x7F)  (banked)
    // MOVF: 0x0080 | (addr & 0x7F) | 0x0100 (banked)
    // MOVLB: 0x0000 | (bank << 4)  (actually 0x0000 | (bank & 0x0F) << 4)
    // BCF/BSF: 0x1000 | (bit << 7) | (addr & 0x7F)  (banked)
    // NOP: 0x0000
    // CLRF: 0x0180 | (addr & 0x7F)  (banked)
    // ADDLW: 0x0E00 | (lit & 0xFF)
    // MOVLW: 0x0C00 | (lit & 0xFF)
    // ANDLW: 0x0B00 | (lit & 0xFF)
    // IORLW: 0x0A00 | (lit & 0xFF)
    // XORLW: 0x0A00 | (lit & 0xFF)  (actually 0x0A00 for XORLW? No, XORLW is 0x0A00? Let's use correct)
    // For simplicity, we'll use NOP and direct memory writes via MOVWF/MOVF

    // Stack addresses
    localparam logic [15:0] aSTKPTR = 16'hFFFC;
    localparam logic [15:0] aTOSL = 16'hFFFD;
    localparam logic [15:0] aTOSH = 16'hFFFE;
    localparam logic [15:0] aTOSU = 16'hFFFF;
    localparam logic [15:0] aSTATUS = 16'hFFD8;
    localparam logic [15:0] aWREG = 16'hFFE8;
    localparam logic [15:0] aFSR0L = 16'hFFE9;
    localparam logic [15:0] aFSR0H = 16'hFFEA;
    localparam logic [15:0] aFSR1L = 16'hFFE1;
    localparam logic [15:0] aFSR1H = 16'hFFE2;
    localparam logic [15:0] aFSR2L = 16'hFFD9;
    localparam logic [15:0] aFSR2H = 16'hFFDA;
    localparam logic [15:0] aBSR = 16'hFFE0;
    localparam logic [15:0] aPRODL = 16'hFFF3;
    localparam logic [15:0] aPRODH = 16'hFFF4;
    localparam logic [15:0] aTABLAT = 16'hFFF5;
    localparam logic [15:0] aTBLPTRL = 16'hFFF6;
    localparam logic [15:0] aTBLPTRH = 16'hFFF7;
    localparam logic [15:0] aTBLPTRU = 16'hFFF8;
    localparam logic [15:0] aPCL = 16'hFFF9;
    localparam logic [15:0] aPCLATH = 16'hFFFA;
    localparam logic [15:0] aPCLATU = 16'hFFFB;
    localparam logic [15:0] aWDTCON = 16'hFFD1;
    localparam logic [15:0] aPRNG = 16'hFFD4;

    // Status bits
    localparam logic [7:0] STATUS_C = 8'h01;
    localparam logic [7:0] STATUS_DC = 8'h02;
    localparam logic [7:0] STATUS_Z = 8'h04;
    localparam logic [7:0] STATUS_OV = 8'h08;
    localparam logic [7:0] STATUS_N = 8'h10;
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
            // Write to instruction memory (not used in this test)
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
            expected_wreg = 8'h00;
            expected_status = 8'h00;
            expected_fsr0l = 8'h00;
            expected_fsr0h = 8'h00;
            expected_fsr1l = 8'h00;
            expected_fsr1h = 8'h00;
            expected_fsr2l = 8'h00;
            expected_fsr2h = 8'h00;
            expected_bsr = 8'h00;
            expected_prodl = 8'h00;
            expected_prodh = 8'h00;
            expected_tablat = 8'h00;
            expected_tblptrl = 8'h00;
            expected_tblptrh = 8'h00;
            expected_tblptru = 8'h00;
            expected_pclath = 8'h00;
            expected_pclatu = 8'h00;
            expected_wdtcon = 8'h00;
            expected_prng = 8'h00;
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

    // Helper task: wait for instruction fetch to complete
    task wait_fetch();
        begin
            // Wait for iwb_stb_o to be asserted and ack
            while (!(iwb_stb_o && iwb_ack_i)) @(posedge clk_i);
            @(posedge clk_i);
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

    // Helper task: check status flags
    task check_status(input [7:0] expected, input string msg);
        logic [7:0] actual;
        begin
            read_data(aSTATUS[DSIZ-1:0], actual);
            if (actual !== expected) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] %s: expected=%h actual=%h", msg, expected, actual);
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
            // CALL is 2-word: first word 0xE000 | (addr[10:0] << 4), second word 0x0000 | (addr[20:11])
            // For simplicity, use 16-bit address: 0xE000 | (0x0100 << 4) = 0xE100
            load_instr(20'h00000, 16'hE100); // CALL 0x0100
            load_instr(20'h00001, 16'h0000); // second word
            // At target, put NOP
            load_instr(20'h00100, 16'h0000); // NOP
            // Execute
            run_cycles(10);
            // After CALL, STKPTR should be 1, TOS should be 0x0002 (return address)
            check_stkptr(8'h01, "CALL should increment STKPTR to 1");
            check_tos(16'h0002, "CALL should push return address 0x0002");
            // PC should be at 0x0100
            // Check via instruction fetch address
            // We'll just check that we're executing at 0x0100 by checking iwb_adr_o
            // (This is approximate; we'll check after a few cycles)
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
            load_instr(20'h00000, 16'h0012); // RETURN
            // Execute
            run_cycles(10);
            // After RETURN, STKPTR should be 0, TOS should be 0x0000 (or unchanged? spec says decrement)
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
            // MOVWF aSTKPTR: 0x0080 | (aSTKPTR & 0x7F) = 0x0080 | 0x7C = 0x00FC
            load_instr(20'h00000, 16'h0C05); // MOVLW 0x05
            load_instr(20'h00001, 16'h00FC); // MOVWF STKPTR
            // Execute
            run_cycles(10);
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
            // Execute
            run_cycles(20);
            check_tos(16'h1234, "Direct write to TOS should set to 0x1234");
        end
    endtask

    // Test 5: stack_overflow - More pushes than stack depth
    task test_stack_overflow();
        begin
            $display("  Testing stack_overflow...");
            reset_dut();
            // Stack depth is 32 (STKPTR is 5 bits, but we'll test with 8-bit)
            // Perform 33 CALLs without returns
            for (int i = 0; i < 33; i++) begin
                load_instr(20'(i*2), 16'hE000 | (16'(i+1) << 4)); // CALL to next address
                load_instr(20'(i*2+1), 16'h0000);
            end
            // Execute enough cycles
            run_cycles(200);
            // After 32 pushes, STKPTR should be 0x1F (31) and overflow flag set
            // Actually, spec says overflow flag is set when stack is full
            // Let's check STKPTR and status
            check_stkptr(8'h1F, "STKPTR should be 0x1F after 32 pushes");
            // Check overflow flag in STATUS
            logic [7:0] status_val;
            read_data(aSTATUS[DSIZ-1:0], status_val);
            if (!(status_val & STATUS_STKOVF)) begin
                $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Stack overflow flag should be set");
            end
        end
    endtask

    // Test 6: stack_underflow - More pops than stack depth
    task test_stack_underflow();
        begin
            $display("  Testing stack_underflow...");
            reset_dut();
            // Set STKPTR to 0 and perform RETURN
            write_data(aSTKPTR[DSIZ-1:0], 8'h00);
            load_instr(20'h00000, 16'h0012); // RETURN
            // Execute
            run_cycles(10);
            // Underflow flag should be set
            logic [7:0] status_val;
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
        #100000;
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Testbench timeout");
    end

endmodule
