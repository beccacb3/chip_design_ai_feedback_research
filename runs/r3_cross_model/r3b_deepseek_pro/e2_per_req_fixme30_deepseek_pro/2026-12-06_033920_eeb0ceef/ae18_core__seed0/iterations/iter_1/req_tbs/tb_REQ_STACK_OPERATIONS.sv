// Testbench for REQ_STACK_OPERATIONS
// Verifies stack push, pop, direct writes to STKPTR/TOS, overflow, and underflow
// for the ae18_core module.

`timescale 1ns / 1ps

module tb_REQ_STACK_OPERATIONS;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    // Instruction Wishbone
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0]     iwb_dat_o;
    logic            iwb_stb_o;
    logic            iwb_we_o;
    logic [1:0]      iwb_sel_o;
    logic [15:0]     iwb_dat_i;
    logic            iwb_ack_i;

    // Data Wishbone
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0]      dwb_dat_o;
    logic            dwb_stb_o;
    logic            dwb_we_o;
    logic [7:0]      dwb_dat_i;
    logic            dwb_ack_i;

    // Other outputs
    logic wb_clk_o;
    logic wb_rst_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .int_i(int_i),
        .inte_i(inte_i),
        .iwb_adr_o(iwb_adr_o),
        .iwb_dat_o(iwb_dat_o),
        .iwb_stb_o(iwb_stb_o),
        .iwb_we_o(iwb_we_o),
        .iwb_sel_o(iwb_sel_o),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_adr_o(dwb_adr_o),
        .dwb_dat_o(dwb_dat_o),
        .dwb_stb_o(dwb_stb_o),
        .dwb_we_o(dwb_we_o),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .wb_clk_o(wb_clk_o),
        .wb_rst_o(wb_rst_o)
    );

    // Special function register addresses (from DUT parameters)
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;

    // Memory models
    logic [15:0] i_mem [0:((1<<ISIZ)-1)];
    logic [7:0]  d_mem [0:((1<<DSIZ)-1)];

    // Test control
    integer i;
    integer next_instr_addr;

    // Result storage addresses in data memory
    localparam [DSIZ-1:0] RESULT_STKPTR = 12'h000;
    localparam [DSIZ-1:0] RESULT_TOSL   = 12'h001;
    localparam [DSIZ-1:0] RESULT_TOSH   = 12'h002;
    localparam [DSIZ-1:0] RESULT_TOSU   = 12'h003;

    // Clock generation
    initial clk_i = 0;
    always #5 clk_i = ~clk_i;  // 100 MHz clock

    // Reset generation
    task automatic apply_reset;
    begin
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        repeat(10) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(5) @(posedge clk_i);
    end
    endtask

    // Instruction memory initialization
    task automatic init_imem;
        input integer addr;
        input [15:0] data;
    begin
        i_mem[addr] = data;
    end
    endtask

    // Data memory initialization
    task automatic init_dmem;
        input integer addr;
        input [7:0] data;
    begin
        d_mem[addr] = data;
    end
    endtask

    // Wishbone instruction fetch handler
    // Drives response on posedge with small delay to avoid races
    task automatic handle_iwb;
        reg [ISIZ-1:0] addr_word;
    begin
        forever begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_ack_i) begin
                addr_word = iwb_adr_o[ISIZ-1:1];
                iwb_ack_i <= #1 1'b1;
                iwb_dat_i <= #1 i_mem[addr_word];
                @(posedge clk_i);
                iwb_ack_i <= #1 1'b0;
            end
        end
    end
    endtask

    // Wishbone data access handler
    // Drives response on posedge with small delay to avoid races
    task automatic handle_dwb;
    begin
        forever begin
            @(posedge clk_i);
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= #1 1'b1;
                if (dwb_we_o) begin
                    d_mem[dwb_adr_o] <= #1 dwb_dat_o;
                end else begin
                    dwb_dat_i <= #1 d_mem[dwb_adr_o];
                end
                @(posedge clk_i);
                dwb_ack_i <= #1 1'b0;
            end
        end
    end
    endtask

    // Initialize all instruction memory to NOPs
    task automatic clear_imem;
    begin
        for (i = 0; i < (1<<ISIZ); i = i + 1) begin
            i_mem[i] = 16'h0000; // NOP
        end
    end
    endtask

    // Initialize all data memory to zeros
    task automatic clear_dmem;
    begin
        for (i = 0; i < (1<<DSIZ); i = i + 1) begin
            d_mem[i] = 8'h00;
        end
    end
    endtask

    // Load a CALL instruction at given address
    // CALL is 2 words: 0xEC kk, 0xF0 kk (20-bit target)
    task automatic load_call;
        input [ISIZ-1:0] addr;
        input [19:0] target_addr;
    begin
        i_mem[addr]   = {8'hEC, target_addr[7:0]};
        i_mem[addr+1] = {8'hF0, target_addr[19:8]};
    end
    endtask

    // Load a RETURN instruction (0x12 0x00)
    task automatic load_return;
        input [ISIZ-1:0] addr;
    begin
        i_mem[addr] = 16'h0012;
    end
    endtask

    // Load a MOVLW instruction (0x0E kk)
    task automatic load_movlw;
        input [ISIZ-1:0] addr;
        input [7:0] literal;
    begin
        i_mem[addr] = {8'h0E, literal};
    end
    endtask

    // Load a MOVWF instruction (write WREG to file register)
    // MOVWF f: 0110 111a aaaa aaaa -> 0x6E with 8-bit file address
    task automatic load_movwf;
        input [ISIZ-1:0] addr;
        input [7:0] file_addr;
    begin
        i_mem[addr] = {8'h6E, file_addr};
    end
    endtask

    // Load a MOVF instruction (read file register)
    // MOVF f,d: 0101 00da aaaa aaaa
    task automatic load_movf;
        input [ISIZ-1:0] addr;
        input [7:0] file_addr;
        input d; // 0 = WREG, 1 = file
    begin
        if (d == 0)
            i_mem[addr] = {8'h50, file_addr};
        else
            i_mem[addr] = {8'h52, file_addr};
    end
    endtask

    // Load a GOTO instruction (2 words: 0xEF kk, 0xF0 kk)
    task automatic load_goto;
        input [ISIZ-1:0] addr;
        input [19:0] target_addr;
    begin
        i_mem[addr]   = {8'hEF, target_addr[7:0]};
        i_mem[addr+1] = {8'hF0, target_addr[19:8]};
    end
    endtask

    // Wait for specific number of clock cycles
    task automatic wait_cycles;
        input integer n;
    begin
        repeat(n) @(posedge clk_i);
    end
    endtask

    // Generate code to read SFR and store to data memory
    // Returns next available instruction address
    task automatic gen_read_sfr;
        input [ISIZ-1:0] instr_addr;
        input [7:0] sfr_addr;
        input [DSIZ-1:0] result_addr;
        output [ISIZ-1:0] next_addr;
    begin
        load_movf(instr_addr, sfr_addr, 0);           // read SFR into WREG
        load_movwf(instr_addr + 1, result_addr[7:0]); // write WREG to result
        next_addr = instr_addr + 2;
    end
    endtask

    // Generate code to write immediate to SFR
    // Returns next available instruction address
    task automatic gen_write_sfr;
        input [ISIZ-1:0] instr_addr;
        input [7:0] literal;
        input [7:0] sfr_addr;
        output [ISIZ-1:0] next_addr;
    begin
        load_movlw(instr_addr, literal);
        load_movwf(instr_addr + 1, sfr_addr);
        next_addr = instr_addr + 2;
    end
    endtask

    // Main test sequence
    initial begin
        // Initialize memory models
        clear_imem();
        clear_dmem();

        // Apply reset
        apply_reset();

        // Fork bus handlers
        fork
            handle_iwb();
            handle_dwb();
        join_none

        // Wait for reset to complete
        wait_cycles(10);

        // ============================================
        // TEST 1: Stack Push (CALL instruction)
        // Verifies STKPTR increments and TOS holds return address
        // ============================================
        $display("TEST 1: Stack Push via CALL");
        clear_imem();
        clear_dmem();
        // Program:
        // 0x0000: CALL 0x0100
        // 0x0002: GOTO 0x0002 (halt)
        // 0x0100: Read STKPTR, TOSL, TOSH, TOSU to results
        // 0x0108: GOTO 0x0108 (halt)
        load_call(20'h00000, 20'h00100);
        load_goto(20'h00002, 20'h00002); // halt at 0x0002
        // At 0x0100: read stack state
        gen_read_sfr(20'h00100, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSL[7:0], RESULT_TOSL, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSH[7:0], RESULT_TOSH, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSU[7:0], RESULT_TOSU, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr); // halt

        // Run for enough cycles to complete
        wait_cycles(80);

        // After CALL, STKPTR should be 1
        if (d_mem[RESULT_STKPTR][4:0] !== 5'h01) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST1: Expected STKPTR=1 after CALL, got %h",
                   d_mem[RESULT_STKPTR][4:0]);
        end
        // TOS should hold return address (0x0002: next instruction after CALL)
        if ({d_mem[RESULT_TOSU][3:0], d_mem[RESULT_TOSH], d_mem[RESULT_TOSL]} !== 20'h00002) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST1: Expected TOS=0x00002 after CALL, got %h%h%h",
                   d_mem[RESULT_TOSU][3:0], d_mem[RESULT_TOSH], d_mem[RESULT_TOSL]);
        end
        $display("TEST 1 PASSED");

        // ============================================
        // TEST 2: Stack Pop (RETURN instruction)
        // Verifies STKPTR decrements on RETURN
        // ============================================
        $display("TEST 2: Stack Pop via RETURN");
        clear_imem();
        clear_dmem();
        // Program:
        // 0x0000: CALL 0x0100
        // 0x0002: NOP
        // 0x0003: Read STKPTR to result (should be 0 after return)
        // 0x0005: GOTO 0x0005
        // 0x0100: RETURN
        load_call(20'h00000, 20'h00100);
        load_return(20'h00100);
        gen_read_sfr(20'h00003, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr);

        wait_cycles(80);

        if (d_mem[RESULT_STKPTR][4:0] !== 5'h00) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST2: Expected STKPTR=0 after RETURN, got %h",
                   d_mem[RESULT_STKPTR][4:0]);
        end
        $display("TEST 2 PASSED");

        // ============================================
        // TEST 3: Multiple Stack Pushes
        // Verifies STKPTR increments correctly for nested calls
        // ============================================
        $display("TEST 3: Multiple Stack Operations");
        clear_imem();
        clear_dmem();
        // Program:
        // 0x0000: CALL 0x0100
        // 0x0002: CALL 0x0200
        // 0x0004: CALL 0x0300
        // 0x0006: NOP
        // 0x0007: Read STKPTR (should be 3)
        // 0x0009: Read TOS (should be 0x0006)
        // 0x000C: GOTO 0x000C (halt)
        // 0x0100: RETURN
        // 0x0200: RETURN
        // 0x0300: Read STKPTR (should be 3), TOS (should be 0x0006), then RETURN
        load_call(20'h00000, 20'h00100);
        load_call(20'h00002, 20'h00200);
        load_call(20'h00004, 20'h00300);
        // At 0x0006: NOP (default)
        // At 0x0007: read results after all returns? No, we halt before returns.
        // Let's read at 0x0300 (deepest level) and halt there.
        // Subroutines
        load_return(20'h00100);
        load_return(20'h00200);
        // At 0x0300: read stack, then halt
        gen_read_sfr(20'h00300, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSL[7:0], RESULT_TOSL, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSH[7:0], RESULT_TOSH, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSU[7:0], RESULT_TOSU, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr); // halt

        wait_cycles(120);

        // Expected: 3 pushes, so STKPTR = 3
        if (d_mem[RESULT_STKPTR][4:0] !== 5'h03) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST3: Expected STKPTR=3 after 3 CALLs, got %h",
                   d_mem[RESULT_STKPTR][4:0]);
        end
        // TOS should be return address 0x0006 (next instruction after third CALL)
        if ({d_mem[RESULT_TOSU][3:0], d_mem[RESULT_TOSH], d_mem[RESULT_TOSL]} !== 20'h00006) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST3: Expected TOS=0x00006 after 3 CALLs, got %h%h%h",
                   d_mem[RESULT_TOSU][3:0], d_mem[RESULT_TOSH], d_mem[RESULT_TOSL]);
        end
        $display("TEST 3 PASSED");

        // ============================================
        // TEST 4: Direct Write to STKPTR
        // Verifies STKPTR can be written directly
        // ============================================
        $display("TEST 4: Direct Write to STKPTR");
        clear_imem();
        clear_dmem();
        // Program:
        // 0x0000: MOVLW 0x05
        // 0x0001: MOVWF STKPTR
        // 0x0002: Read STKPTR
        // 0x0004: Halt
        gen_write_sfr(20'h00000, 8'h05, aSTKPTR[7:0], next_instr_addr);
        gen_read_sfr(next_instr_addr, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr);

        wait_cycles(60);

        if (d_mem[RESULT_STKPTR][4:0] !== 5'h05) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST4: Expected STKPTR=5 after direct write, got %h",
                   d_mem[RESULT_STKPTR][4:0]);
        end
        $display("TEST 4 PASSED");

        // ============================================
        // TEST 5: Direct Write to TOS registers
        // Verifies TOSL, TOSH, TOSU can be written directly
        // ============================================
        $display("TEST 5: Direct Write to TOS registers");
        clear_imem();
        clear_dmem();
        // Program:
        // Write 0xAA to TOSL, 0xBB to TOSH, 0x0C to TOSU
        // Read them back
        gen_write_sfr(20'h00000, 8'hAA, aTOSL[7:0], next_instr_addr);
        gen_write_sfr(next_instr_addr, 8'hBB, aTOSH[7:0], next_instr_addr);
        gen_write_sfr(next_instr_addr, 8'h0C, aTOSU[7:0], next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSL[7:0], RESULT_TOSL, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSH[7:0], RESULT_TOSH, next_instr_addr);
        gen_read_sfr(next_instr_addr, aTOSU[7:0], RESULT_TOSU, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr);

        wait_cycles(100);

        if (d_mem[RESULT_TOSL] !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST5: Expected TOSL=AA, got %h", d_mem[RESULT_TOSL]);
        end
        if (d_mem[RESULT_TOSH] !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST5: Expected TOSH=BB, got %h", d_mem[RESULT_TOSH]);
        end
        if (d_mem[RESULT_TOSU] !== 8'h0C) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST5: Expected TOSU=0C, got %h", d_mem[RESULT_TOSU]);
        end
        $display("TEST 5 PASSED");

        // =============================================
        // TEST 6: Stack Overflow
        // Verifies STKOVF flag is set when stack overflows
        // =============================================
        $display("TEST 6: Stack Overflow");
        clear_imem();
        clear_dmem();
        // Program:
        // Set STKPTR to 31 (full)
        // Then do a CALL to trigger overflow
        // Read STKPTR and overflow flag
        gen_write_sfr(20'h00000, 8'h1F, aSTKPTR[7:0], next_instr_addr); // STKPTR = 31
        load_call(next_instr_addr, 20'h00100); // CALL should cause overflow
        // At 0x0100: read STKPTR
        gen_read_sfr(20'h00100, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr);

        wait_cycles(100);

        // Check overflow flag (bit 7 of STKPTR)
        if (d_mem[RESULT_STKPTR][7] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST6: Expected STKOVF=1 after overflow, got %h",
                   d_mem[RESULT_STKPTR]);
        end
        $display("TEST 6 PASSED");

        // ============================================
        // TEST 7: Stack Underflow
        // Verifies STKUNF flag is set when stack underflows
        // ============================================
        $display("TEST 7: Stack Underflow");
        clear_imem();
        clear_dmem();
        // Program:
        // Set STKPTR to 0
        // Then do a RETURN to trigger underflow
        // Read STKPTR and underflow flag
        gen_write_sfr(20'h00000, 8'h00, aSTKPTR[7:0], next_instr_addr); // STKPTR = 0
        load_return(next_instr_addr); // RETURN should cause underflow
        // After RETURN, read STKPTR
        gen_read_sfr(next_instr_addr + 1, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr);

        wait_cycles(100);

        // Check underflow flag (bit 6 of STKPTR)
        if (d_mem[RESULT_STKPTR][6] !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST7: Expected STKUNF=1 after underflow, got %h",
                   d_mem[RESULT_STKPTR]);
        end
        $display("TEST 7 PASSED");

        // ============================================
        // TEST 8: Stack Push, modify TOS, Pop
        // Verifies that modifying TOS changes return address
        // ============================================
        $display("TEST 8: Stack Push, modify TOS, Pop");
        clear_imem();
        clear_dmem();
        // Program:
        // CALL 0x0100
        // Halt at 0x0002
        // 0x0100: Write new value to TOSL (modify return address to 0x0004)
        //         Clear TOSH, TOSU
        //         RETURN (should go to 0x0004)
        // 0x0004: Read STKPTR (should be 0)
        //         Halt
        load_call(20'h00000, 20'h00100);
        load_goto(20'h00002, 20'h00002); // halt if returns here
        // At 0x0100: modify TOSL to 0x04 (so return address becomes 0x0004)
        gen_write_sfr(20'h00100, 8'h04, aTOSL[7:0], next_instr_addr);
        // Also need to clear TOSH, TOSU to ensure address is 0x0004
        gen_write_sfr(next_instr_addr, 8'h00, aTOSH[7:0], next_instr_addr);
        gen_write_sfr(next_instr_addr, 8'h00, aTOSU[7:0], next_instr_addr);
        load_return(next_instr_addr);
        // At 0x0004: read STKPTR (should be 0)
        gen_read_sfr(20'h00004, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr);

        wait_cycles(120);

        if (d_mem[RESULT_STKPTR][4:0] !== 5'h00) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST8: Expected STKPTR=0 after modified return, got %h",
                   d_mem[RESULT_STKPTR][4:0]);
        end
        $display("TEST 8 PASSED");

        // ============================================
        // TEST 9: Clear overflow/underflow flags
        // Verifies STKOVF and STKUNF can be cleared by writing to STKPTR
        // ============================================
        $display("TEST 9: Clear overflow/underflow flags");
        clear_imem();
        clear_dmem();
        // Program:
        // Set STKPTR to 31, do CALL to set overflow
        // Then clear overflow flag by writing to STKPTR with bit7=0
        // Read STKPTR to verify flag cleared
        gen_write_sfr(20'h00000, 8'h1F, aSTKPTR[7:0], next_instr_addr);
        load_call(next_instr_addr, 20'h00100);
        // At 0x0100: clear STKOVF by writing STKPTR with bit7=0
        gen_write_sfr(20'h00100, 8'h1F, aSTKPTR[7:0], next_instr_addr); // STKPTR=31, STKOVF=0
        gen_read_sfr(next_instr_addr, aSTKPTR[7:0], RESULT_STKPTR, next_instr_addr);
        load_goto(next_instr_addr, next_instr_addr);

        wait_cycles(100);

        if (d_mem[RESULT_STKPTR][7] !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] TEST9: Expected STKOVF=0 after clearing, got %h",
                   d_mem[RESULT_STKPTR]);
        end
        $display("TEST 9 PASSED");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_STACK_OPERATIONS]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #1000000;
        $fatal(1, "FAIL: [REQ_STACK_OPERATIONS] Timeout - simulation did not complete");
    end

endmodule
