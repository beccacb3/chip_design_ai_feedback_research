`timescale 1ns / 1ps

module tb_REQ_ALU_EXECUTION;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;

    wire wb_clk_o;
    wire wb_rst_o;
    wire [ISIZ-1:0] iwb_adr_o;
    wire [15:0] iwb_dat_o;
    wire iwb_stb_o;
    wire iwb_we_o;
    wire [1:0] iwb_sel_o;
    wire [DSIZ-1:0] dwb_adr_o;
    wire [7:0] dwb_dat_o;
    wire dwb_stb_o;
    wire dwb_we_o;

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
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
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
        .dwb_we_o(dwb_we_o)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    reg [15:0] imem [0:1023];
    reg [15:0] iwb_dat_i_reg;
    reg iwb_ack_i_reg;

    assign iwb_dat_i = iwb_dat_i_reg;
    assign iwb_ack_i = iwb_ack_i_reg;

    // Data memory model
    reg [7:0] dmem [0:4095];
    reg [7:0] dwb_dat_i_reg;
    reg dwb_ack_i_reg;

    assign dwb_dat_i = dwb_dat_i_reg;
    assign dwb_ack_i = dwb_ack_i_reg;

    // Internal DUT register addresses (from specification)
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aSTATUS = 16'hFFD8;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aPCL    = 16'hFFF9;
    localparam [15:0] aPCLATH = 16'hFFFA;
    localparam [15:0] aPCLATU = 16'hFFFB;
    localparam [15:0] aPRODL  = 16'hFFF3;
    localparam [15:0] aPRODH  = 16'hFFF4;
    localparam [15:0] aSTKPTR = 16'hFFFC;
    localparam [15:0] aTOSL   = 16'hFFFD;
    localparam [15:0] aTOSH   = 16'hFFFE;
    localparam [15:0] aTOSU   = 16'hFFFF;

    // Status flag bit positions in STATUS register
    localparam [2:0] STATUS_C  = 0;
    localparam [2:0] STATUS_DC = 1;
    localparam [2:0] STATUS_Z  = 2;
    localparam [2:0] STATUS_OV = 3;
    localparam [2:0] STATUS_N  = 4;

    // ====================================================================
    // PIC18 Instruction Encoding Helpers
    // ====================================================================
    // These functions encode standard PIC18 instructions.
    // Format: [15:0] instruction word.
    // For two-word instructions (CALL, GOTO, MOVFF), the second word
    // is placed at the next address.

    // ADDWF f,d,a : 0010 01da ffff ffff
    function automatic logic [15:0] instr_ADDWF(input [7:0] f, input d, input a);
        return {3'b001, 2'b00, 1'b1, d, a, f};
    endfunction

    // ADDWFC f,d,a : 0010 00da ffff ffff
    function automatic logic [15:0] instr_ADDWFC(input [7:0] f, input d, input a);
        return {3'b001, 2'b00, 1'b0, d, a, f};
    endfunction

    // SUBWF f,d,a : 0101 11da ffff ffff
    function automatic logic [15:0] instr_SUBWF(input [7:0] f, input d, input a);
        return {3'b010, 2'b11, 1'b1, d, a, f};
    endfunction

    // SUBWFB f,d,a : 0101 01da ffff ffff
    function automatic logic [15:0] instr_SUBWFB(input [7:0] f, input d, input a);
        return {3'b010, 2'b10, 1'b1, d, a, f};
    endfunction

    // NEGF f,a : 0110 110a ffff ffff
    function automatic logic [15:0] instr_NEGF(input [7:0] f, input a);
        return {3'b011, 2'b01, 1'b1, 1'b0, a, f};
    endfunction

    // RLCF f,d,a : 0011 01da ffff ffff
    function automatic logic [15:0] instr_RLCF(input [7:0] f, input d, input a);
        return {3'b001, 2'b10, 1'b1, d, a, f};
    endfunction

    // RRCF f,d,a : 0011 00da ffff ffff
    function automatic logic [15:0] instr_RRCF(input [7:0] f, input d, input a);
        return {3'b001, 2'b10, 1'b0, d, a, f};
    endfunction

    // RLNCF f,d,a : 0100 01da ffff ffff
    function automatic logic [15:0] instr_RLNCF(input [7:0] f, input d, input a);
        return {3'b010, 2'b00, 1'b1, d, a, f};
    endfunction

    // RRNCF f,d,a : 0100 00da ffff ffff
    function automatic logic [15:0] instr_RRNCF(input [7:0] f, input d, input a);
        return {3'b010, 2'b00, 1'b0, d, a, f};
    endfunction

    // SWAPF f,d,a : 0011 10da ffff ffff
    function automatic logic [15:0] instr_SWAPF(input [7:0] f, input d, input a);
        return {3'b001, 2'b11, 1'b0, d, a, f};
    endfunction

    // ANDWF f,d,a : 0001 01da ffff ffff
    function automatic logic [15:0] instr_ANDWF(input [7:0] f, input d, input a);
        return {3'b000, 2'b10, 1'b1, d, a, f};
    endfunction

    // IORWF f,d,a : 0001 00da ffff ffff
    function automatic logic [15:0] instr_IORWF(input [7:0] f, input d, input a);
        return {3'b000, 2'b10, 1'b0, d, a, f};
    endfunction

    // XORWF f,d,a : 0001 10da ffff ffff
    function automatic logic [15:0] instr_XORWF(input [7:0] f, input d, input a);
        return {3'b000, 2'b11, 1'b0, d, a, f};
    endfunction

    // MULWF f,a : 0000 001a ffff ffff
    function automatic logic [15:0] instr_MULWF(input [7:0] f, input a);
        return {3'b000, 2'b00, 1'b0, 1'b0, a, f};
    endfunction

    // MOVLW k : 0000 1110 kkkk kkkk
    function automatic logic [15:0] instr_MOVLW(input [7:0] k);
        return {4'b0000, 4'b1110, k};
    endfunction

    // MOVWF f,a : 0110 111a ffff ffff
    function automatic logic [15:0] instr_MOVWF(input [7:0] f, input a);
        return {3'b011, 2'b01, 1'b1, 1'b1, a, f};
    endfunction

    // MOVF f,d,a : 0101 00da ffff ffff
    function automatic logic [15:0] instr_MOVF(input [7:0] f, input d, input a);
        return {3'b010, 2'b10, 1'b0, d, a, f};
    endfunction

    // CLRF f,a : 0110 101a ffff ffff
    function automatic logic [15:0] instr_CLRF(input [7:0] f, input a);
        return {3'b011, 2'b01, 1'b0, 1'b0, a, f};
    endfunction

    // BCF f,b,a : 1001 bbba ffff ffff
    function automatic logic [15:0] instr_BCF(input [7:0] f, input [2:0] b, input a);
        return {3'b100, 1'b1, b, a, f};
    endfunction

    // BSF f,b,a : 1000 bbba ffff ffff
    function automatic logic [15:0] instr_BSF(input [7:0] f, input [2:0] b, input a);
        return {3'b100, 1'b0, b, a, f};
    endfunction

    // GOTO k : 1110 1111 kkkk kkkk (first word), 1111 kkkk kkkk kkkk (second word)
    function automatic logic [15:0] instr_GOTO_hi(input [19:0] k);
        return {4'b1110, 4'b1111, k[19:8]};
    endfunction
    function automatic logic [15:0] instr_GOTO_lo(input [19:0] k);
        return {4'b1111, k[7:0], 4'b0000};
    endfunction

    // ====================================================================
    // Helper function to compute expected STATUS register value
    // ====================================================================
    function automatic logic [7:0] compute_status(
        input logic [7:0] result,
        input logic       c,
        input logic       dc,
        input logic       ov,
        input logic       n
    );
        logic [7:0] status;
        status = 8'h00;
        status[STATUS_C]  = c;
        status[STATUS_DC] = dc;
        status[STATUS_Z]  = (result == 8'h00);
        status[STATUS_OV] = ov;
        status[STATUS_N]  = result[7];
        return status;
    endfunction

    // ====================================================================
    // Bus handling tasks
    // ====================================================================

    task automatic reset_dut();
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i_reg = 16'h0000;
        iwb_ack_i_reg = 1'b0;
        dwb_dat_i_reg = 8'h00;
        dwb_ack_i_reg = 1'b0;
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    task automatic write_dmem(input [15:0] addr, input [7:0] data);
        dmem[addr[11:0]] = data;
    endtask

    task automatic read_dmem(input [15:0] addr, output [7:0] data);
        data = dmem[addr[11:0]];
    endtask

    task automatic write_imem(input [19:0] addr, input [15:0] data);
        imem[addr[9:0]] = data;
    endtask

    task automatic handle_ibus();
        if (iwb_stb_o && !iwb_ack_i_reg) begin
            iwb_dat_i_reg <= imem[iwb_adr_o[9:0]];
            iwb_ack_i_reg <= 1'b1;
        end else if (!iwb_stb_o) begin
            iwb_ack_i_reg <= 1'b0;
        end
    endtask

    task automatic handle_dbus();
        if (dwb_stb_o && !dwb_ack_i_reg) begin
            if (dwb_we_o) begin
                dmem[dwb_adr_o[11:0]] <= dwb_dat_o;
            end else begin
                dwb_dat_i_reg <= dmem[dwb_adr_o[11:0]];
            end
            dwb_ack_i_reg <= 1'b1;
        end else if (!dwb_stb_o) begin
            dwb_ack_i_reg <= 1'b0;
        end
    endtask

    task automatic run_cycles(input int num_cycles);
        for (int i = 0; i < num_cycles; i++) begin
            @(negedge clk_i);
            handle_ibus();
            handle_dbus();
        end
    endtask

    // ====================================================================
    // Test setup and execution
    // ====================================================================

    // Program a sequence of instructions starting at address 0.
    // The sequence:
    //   0: MOVLW init_wreg   (load WREG)
    //   1: MOVWF 0x00,0      (store WREG to file register 0x00)
    //   2: MOVLW init_status (load STATUS value)
    //   3: MOVWF aSTATUS,0   (write STATUS)
    //   4: MOVF 0x00,0,0     (read file 0x00 back into WREG)
    //   5: <ALU instruction> (operates on WREG and file 0x00)
    //   6: GOTO 0x0006       (infinite loop)
    task automatic setup_alu_test(
        input [15:0] alu_instruction,
        input [7:0]  init_wreg,
        input [7:0]  init_status,
        input [7:0]  file_val
    );
        integer addr;
        // Reset
        reset_dut();

        // Initialize data memory with register values
        write_dmem(aBSR, 8'h00);
        write_dmem(aFSR0L, 8'h00);
        write_dmem(aFSR0H, 8'h00);
        write_dmem(aFSR1L, 8'h00);
        write_dmem(aFSR1H, 8'h00);
        write_dmem(aFSR2L, 8'h00);
        write_dmem(aFSR2H, 8'h00);
        write_dmem(aPRODL, 8'h00);
        write_dmem(aPRODH, 8'h00);
        write_dmem(aSTKPTR, 8'h00);
        write_dmem(aTOSL, 8'h00);
        write_dmem(aTOSH, 8'h00);
        write_dmem(aTOSU, 8'h00);
        write_dmem(aPCL, 8'h00);
        write_dmem(aPCLATH, 8'h00);
        write_dmem(aPCLATU, 8'h00);

        // Write the file register value at address 0x00 in data memory
        write_dmem(16'h0000, file_val);

        // Build instruction sequence
        addr = 0;
        // 0: MOVLW init_wreg
        write_imem(addr, instr_MOVLW(init_wreg));
        addr = addr + 1;
        // 1: MOVWF 0x00,0  (store WREG to file 0x00, access bank 0)
        write_imem(addr, instr_MOVWF(8'h00, 1'b0));
        addr = addr + 1;
        // 2: MOVLW init_status
        write_imem(addr, instr_MOVLW(init_status));
        addr = addr + 1;
        // 3: MOVWF aSTATUS,0  (write STATUS register)
        write_imem(addr, instr_MOVWF(aSTATUS[7:0], 1'b0));
        addr = addr + 1;
        // 4: MOVF 0x00,0,0  (read file 0x00 into WREG)
        write_imem(addr, instr_MOVF(8'h00, 1'b0, 1'b0));
        addr = addr + 1;
        // 5: ALU instruction
        write_imem(addr, alu_instruction);
        addr = addr + 1;
        // 6: GOTO 0x0006 (infinite loop)
        write_imem(addr, instr_GOTO_hi(20'h00006));
        addr = addr + 1;
        write_imem(addr, instr_GOTO_lo(20'h00006));
        addr = addr + 1;

        // Clear bus acknowledge signals
        iwb_ack_i_reg = 1'b0;
        dwb_ack_i_reg = 1'b0;
    endtask

    task automatic execute_and_check(
        input [7:0]  exp_wreg_val,
        input [7:0]  exp_status_val,
        input [7:0]  exp_prodl_val,
        input [7:0]  exp_prodh_val,
        input string  test_name
    );
        logic [7:0] read_wreg;
        logic [7:0] read_status;
        logic [7:0] read_prodl;
        logic [7:0] read_prodh;

        // Run enough cycles for the entire instruction sequence to execute
        // Each instruction takes ~4 cycles (fetch + execute), plus some margin
        run_cycles(60);

        // Read back results from data memory
        read_dmem(aWREG, read_wreg);
        read_dmem(aSTATUS, read_status);
        read_dmem(aPRODL, read_prodl);
        read_dmem(aPRODH, read_prodh);

        // Check WREG
        if (read_wreg !== exp_wreg_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: WREG mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_wreg_val, read_wreg);
        end

        // Check STATUS
        if (read_status !== exp_status_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: STATUS mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_status_val, read_status);
        end

        // Check PRODL
        if (read_prodl !== exp_prodl_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: PRODL mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_prodl_val, read_prodl);
        end

        // Check PRODH
        if (read_prodh !== exp_prodh_val) begin
            $fatal(1, "FAIL: [REQ_ALU_EXECUTION] %s: PRODH mismatch. Expected 0x%02h, got 0x%02h",
                   test_name, exp_prodh_val, read_prodh);
        end

        $display("PASS: %s", test_name);
    endtask

    // ====================================================================
    // ALU Operation Test Tasks
    // ====================================================================

    // ADD: ADDWF f,d,a — ADD WREG and file register
    task automatic test_alu_add();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] sum9;

        // Test 1: Basic add, result to WREG (d=0)
        wreg_val = 8'h12;
        file_val = 8'h34;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val};
        result = sum9[7:0];
        c = sum9[8];
        dc = ({1'b0, wreg_val[3:0]} + {1'b0, file_val[3:0]}) > 4'hF;
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]);
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // ADDWF 0x00, 0, 0 (d=0 -> WREG, a=0 -> access bank)
        instr = instr_ADDWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_add_basic");

        // Test 2: Add with zero operands
        wreg_val = 8'h00;
        file_val = 8'h00;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val};
        result = sum9[7:0];
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_ADDWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "add_zero_operands");

        // Test 3: Add with maximum operands (0xFF + 0xFF)
        wreg_val = 8'hFF;
        file_val = 8'hFF;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val};
        result = sum9[7:0];
        c = 1'b1;
        dc = 1'b1;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_ADDWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "add_maximum_operands");
    endtask

    // ADDC: ADDWFC f,d,a — ADD WREG and file register with Carry
    task automatic test_alu_addc();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] sum9;

        // Test 1: Add with carry = 0
        wreg_val = 8'h12;
        file_val = 8'h34;
        c_in = 1'b0;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val} + {8'b0, c_in};
        result = sum9[7:0];
        c = sum9[8];
        dc = ({1'b0, wreg_val[3:0]} + {1'b0, file_val[3:0]} + {4'b0, c_in}) > 4'hF;
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // ADDWFC 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_ADDWFC(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_addc_carry0");

        // Test 2: Add with carry = 1
        wreg_val = 8'h12;
        file_val = 8'h34;
        c_in = 1'b1;
        sum9 = {1'b0, wreg_val} + {1'b0, file_val} + {8'b0, c_in};
        result = sum9[7:0];
        c = sum9[8];
        dc = ({1'b0, wreg_val[3:0]} + {1'b0, file_val[3:0]} + {4'b0, c_in}) > 4'hF;
        ov = ((wreg_val[7] == file_val[7]) && (result[7] != wreg_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // Set STATUS with C=1
        instr = instr_ADDWFC(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, {1'b1, 7'b0}, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_addc_carry1");
    endtask

    // SUB: SUBWF f,d,a — Subtract WREG from file register
    task automatic test_alu_sub();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] diff9;

        // Test 1: Basic subtract (file - WREG)
        wreg_val = 8'h12;
        file_val = 8'h56;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val};
        result = diff9[7:0];
        c = !diff9[8];  // Borrow is inverse of carry
        dc = (file_val[3:0] >= wreg_val[3:0]);
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // SUBWF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_SUBWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_sub_basic");

        // Test 2: Subtract equal operands
        wreg_val = 8'h55;
        file_val = 8'h55;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val};
        result = diff9[7:0];
        c = 1'b1;  // No borrow
        dc = 1'b1;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_SUBWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "subtract_equal_operands");

        // Test 3: Subtract smaller target (result negative)
        wreg_val = 8'h80;
        file_val = 8'h10;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val};
        result = diff9[7:0];
        c = 1'b0;  // Borrow occurred
        dc = 1'b0;
        ov = 1'b1;  // Overflow: positive - negative
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_SUBWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "subtract_smaller_target");
    endtask

    // SUBC: SUBWFB f,d,a — Subtract WREG from file register with Borrow
    task automatic test_alu_subc();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] diff9;
        logic       borrow_in;

        // Test 1: Subtract with borrow = 0 (C=1)
        wreg_val = 8'h12;
        file_val = 8'h56;
        c_in = 1'b1;  // No borrow
        borrow_in = ~c_in;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val} - {8'b0, borrow_in};
        result = diff9[7:0];
        c = !diff9[8];
        dc = (file_val[3:0] >= (wreg_val[3:0] + {3'b0, borrow_in}));
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // SUBWFB 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_SUBWFB(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, {1'b1, 7'b0}, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_subc_borrow0");

        // Test 2: Subtract with borrow = 1 (C=0)
        wreg_val = 8'h12;
        file_val = 8'h56;
        c_in = 1'b0;  // Borrow
        borrow_in = ~c_in;
        diff9 = {1'b0, file_val} - {1'b0, wreg_val} - {8'b0, borrow_in};
        result = diff9[7:0];
        c = !diff9[8];
        dc = (file_val[3:0] >= (wreg_val[3:0] + {3'b0, borrow_in}));
        ov = ((file_val[7] != wreg_val[7]) && (result[7] != file_val[7]));
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_SUBWFB(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_subc_borrow1");
    endtask

    // NEG: NEGF f,a — Negate file register
    task automatic test_alu_neg();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;
        logic [8:0] diff9;

        // Test 1: Negate positive number
        file_val = 8'h12;
        diff9 = 9'h000 - {1'b0, file_val};
        result = diff9[7:0];
        c = !diff9[8];  // C=1 if no borrow (result=0), C=0 if borrow
        dc = (4'h0 >= file_val[3:0]) ? 1'b1 : 1'b0;
        ov = (file_val == 8'h80);
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // NEGF 0x00, 0 (a=0, result to WREG via d=0 in NEGF? NEGF always writes to file and WREG)
        // NEGF writes result to both file register and WREG
        instr = instr_NEGF(8'h00, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_positive");

        // Test 2: Negate zero
        file_val = 8'h00;
        diff9 = 9'h000 - {1'b0, file_val};
        result = diff9[7:0];
        c = 1'b1;  // No borrow
        dc = 1'b1;
        ov = 1'b0;
        n = 1'b0;
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_NEGF(8'h00, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_zero");

        // Test 3: Negate 0x80 (overflow case)
        file_val = 8'h80;
        diff9 = 9'h000 - {1'b0, file_val};
        result = diff9[7:0];
        c = 1'b0;  // Borrow occurred
        dc = 1'b0;
        ov = 1'b1;  // Overflow
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_NEGF(8'h00, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_neg_overflow");
    endtask

    // RLC: RLCF f,d,a — Rotate Left through Carry
    task automatic test_alu_rlc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RLC with C=0
        file_val = 8'h85;  // 10000101
        c_in = 1'b0;
        result = {file_val[6:0], c_in};
        c = file_val[7];
        dc = 1'b0;  // DC not affected by rotate
        ov = 1'b0;  // OV not affected
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // RLCF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_RLCF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlc_carry0");

        // Test 2: RLC with C=1
        file_val = 8'h85;
        c_in = 1'b1;
        result = {file_val[6:0], c_in};
        c = file_val[7];
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_RLCF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, 8'h00, {1'b1, 7'b0}, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlc_carry1");
    endtask

    // RRNC: RRNCF f,d,a — Rotate Right without Carry
    task automatic test_alu_rrnc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RRNC
        file_val = 8'h85;  // 10000101
        result = {file_val[0], file_val[7:1]};
        c = 1'b0;  // C not affected by RRNCF
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // RRNCF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_RRNCF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrnc_basic");
    endtask

    // RLNC: RLNCF f,d,a — Rotate Left without Carry
    task automatic test_alu_rlnc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RLNC
        file_val = 8'h85;  // 10000101
        result = {file_val[6:0], file_val[7]};
        c = 1'b0;  // C not affected
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // RLNCF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_RLNCF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rlnc_basic");
    endtask

    // RRC: RRCF f,d,a — Rotate Right through Carry
    task automatic test_alu_rrc();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c_in, c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: RRC with C=0
        file_val = 8'h85;  // 10000101
        c_in = 1'b0;
        result = {c_in, file_val[7:1]};
        c = file_val[0];
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // RRCF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_RRCF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrc_carry0");

        // Test 2: RRC with C=1
        file_val = 8'h85;
        c_in = 1'b1;
        result = {c_in, file_val[7:1]};
        c = file_val[0];
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        instr = instr_RRCF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, 8'h00, {1'b1, 7'b0}, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_rrc_carry1");
    endtask

    // SWAP: SWAPF f,d,a — Swap nibbles
    task automatic test_alu_swap();
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: Swap nibbles
        file_val = 8'hA5;
        result = {file_val[3:0], file_val[7:4]};
        c = 1'b0;  // C not affected
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // SWAPF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_SWAPF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, 8'h00, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_swap_basic");
    endtask

    // AND: ANDWF f,d,a — AND WREG with file register
    task automatic test_alu_and();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: AND
        wreg_val = 8'hF0;
        file_val = 8'h0F;
        result = wreg_val & file_val;
        c = 1'b0;  // AND affects Z and N only
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // ANDWF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_ANDWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_and_basic");
    endtask

    // IOR: IORWF f,d,a — Inclusive OR WREG with file register
    task automatic test_alu_ior();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: IOR
        wreg_val = 8'hF0;
        file_val = 8'h0F;
        result = wreg_val | file_val;
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // IORWF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_IORWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_ior_basic");
    endtask

    // XOR: XORWF f,d,a — Exclusive OR WREG with file register
    task automatic test_alu_xor();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [7:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic       c, dc, ov, n;
        logic [15:0] instr;

        // Test 1: XOR
        wreg_val = 8'hF0;
        file_val = 8'hFF;
        result = wreg_val ^ file_val;
        c = 1'b0;
        dc = 1'b0;
        ov = 1'b0;
        n = result[7];
        exp_status = compute_status(result, c, dc, ov, n);
        exp_wreg = result;
        exp_prodl = 8'h00;
        exp_prodh = 8'h00;

        // XORWF 0x00, 0, 0 (d=0 -> WREG, a=0)
        instr = instr_XORWF(8'h00, 1'b0, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_xor_basic");
    endtask

    // MUL: MULWF f,a — Multiply WREG with file register
    task automatic test_alu_mul();
        logic [7:0] wreg_val;
        logic [7:0] file_val;
        logic [15:0] result;
        logic [7:0] exp_status;
        logic [7:0] exp_wreg;
        logic [7:0] exp_prodl;
        logic [7:0] exp_prodh;
        logic [15:0] instr;

        // Test 1: Multiply
        wreg_val = 8'h12;
        file_val = 8'h34;
        result = wreg_val * file_val;
        exp_prodl = result[7:0];
        exp_prodh = result[15:8];
        // WREG unchanged
        exp_wreg = wreg_val;
        // STATUS unchanged
        exp_status = 8'h00;

        // MULWF 0x00, 0 (a=0)
        instr = instr_MULWF(8'h00, 1'b0);
        setup_alu_test(instr, wreg_val, 8'h00, file_val);
        execute_and_check(exp_wreg, exp_status, exp_prodl, exp_prodh, "alu_mul_basic");
    endtask

    // ====================================================================
    // Main test sequence
    // ====================================================================
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i_reg = 16'h0000;
        iwb_ack_i_reg = 1'b0;
        dwb_dat_i_reg = 8'h00;
        dwb_ack_i_reg = 1'b0;

        // Initialize all memory to zero
        for (int i = 0; i < 1024; i++) imem[i] = 16'h0000;
        for (int i = 0; i < 4096; i++) dmem[i] = 8'h00;

        // Release reset
        repeat(5) @(posedge clk_i);
        rst_i = 1'b0;
        repeat(2) @(posedge clk_i);

        $display("Starting REQ_ALU_EXECUTION tests...");

        // Run all ALU tests
        test_alu_add();
        test_alu_addc();
        test_alu_sub();
        test_alu_subc();
        test_alu_neg();
        test_alu_rlc();
        test_alu_rrnc();
        test_alu_rlnc();
        test_alu_rrc();
        test_alu_swap();
        test_alu_and();
        test_alu_ior();
        test_alu_xor();
        test_alu_mul();

        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_ALU_EXECUTION]");
        $finish;
    end

endmodule
