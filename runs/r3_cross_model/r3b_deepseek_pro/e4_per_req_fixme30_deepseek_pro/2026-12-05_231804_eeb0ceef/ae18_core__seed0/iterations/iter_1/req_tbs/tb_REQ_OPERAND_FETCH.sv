`timescale 1ns / 1ps

module tb_REQ_OPERAND_FETCH;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic clk_i;
    logic rst_i;
    logic [15:0] iwb_dat_i;
    logic iwb_ack_i;
    logic [7:0] dwb_dat_i;
    logic dwb_ack_i;
    logic [1:0] int_i;
    logic [7:6] inte_i;

    logic wb_clk_o;
    logic wb_rst_o;
    logic [ISIZ-1:0] iwb_adr_o;
    logic [15:0] iwb_dat_o;
    logic iwb_stb_o;
    logic iwb_we_o;
    logic [1:0] iwb_sel_o;
    logic [DSIZ-1:0] dwb_adr_o;
    logic [7:0] dwb_dat_o;
    logic dwb_stb_o;
    logic dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
        .clk_i(clk_i),
        .rst_i(rst_i),
        .iwb_dat_i(iwb_dat_i),
        .iwb_ack_i(iwb_ack_i),
        .dwb_dat_i(dwb_dat_i),
        .dwb_ack_i(dwb_ack_i),
        .int_i(int_i),
        .inte_i(inte_i),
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

    // DUT internal state parameters (from specification)
    localparam [1:0] MXSRC_MASK = 2'h2;
    localparam [1:0] MXSRC_LIT  = 2'h3;
    localparam [1:0] MXSRC_WREG = 2'h0;
    localparam [1:0] MXSRC_FILE = 2'h1;

    localparam [1:0] MXTGT_MASK = 2'h2;
    localparam [1:0] MXTGT_LIT  = 2'h3;
    localparam [1:0] MXTGT_WREG = 2'h0;
    localparam [1:0] MXTGT_FILE = 2'h1;

    localparam [1:0] MXBSR_BSR = 2'o3;
    localparam [1:0] MXBSR_BSA = 2'o2;
    localparam [1:0] MXBSR_LIT = 2'o1;
    localparam [1:0] MXBSR_NUL = 2'o0;

    localparam [3:0] MXFSR_INDF0     = 4'h5;
    localparam [3:0] MXFSR_POSTINC0  = 4'h4;
    localparam [3:0] MXFSR_POSTDEC0  = 4'h3;
    localparam [3:0] MXFSR_PREINC0   = 4'h2;
    localparam [3:0] MXFSR_PLUSW0    = 4'h1;
    localparam [3:0] MXFSR_INDF1     = 4'hA;
    localparam [3:0] MXFSR_POSTINC1  = 4'h9;
    localparam [3:0] MXFSR_POSTDEC1  = 4'h8;
    localparam [3:0] MXFSR_PREINC1   = 4'h7;
    localparam [3:0] MXFSR_PLUSW1    = 4'h6;
    localparam [3:0] MXFSR_INDF2     = 4'hF;
    localparam [3:0] MXFSR_POSTINC2  = 4'hE;
    localparam [3:0] MXFSR_POSTDEC2  = 4'hD;
    localparam [3:0] MXFSR_PREINC2   = 4'hC;
    localparam [3:0] MXFSR_PLUSW2    = 4'hB;
    localparam [3:0] MXFSR_NORM      = 4'h0;

    // Special register addresses
    localparam [15:0] aWREG   = 16'hFFE8;
    localparam [15:0] aBSR    = 16'hFFE0;
    localparam [15:0] aFSR0L  = 16'hFFE9;
    localparam [15:0] aFSR0H  = 16'hFFEA;
    localparam [15:0] aFSR1L  = 16'hFFE1;
    localparam [15:0] aFSR1H  = 16'hFFE2;
    localparam [15:0] aFSR2L  = 16'hFFD9;
    localparam [15:0] aFSR2H  = 16'hFFDA;
    localparam [15:0] aINDF0  = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;
    localparam [15:0] aPLUSW0   = 16'hFFEB;
    localparam [15:0] aINDF1  = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1  = 16'hFFE4;
    localparam [15:0] aPLUSW1   = 16'hFFE3;
    localparam [15:0] aINDF2  = 16'hFFDF;
    localparam [15:0] aPOSTINC2 = 16'hFFDE;
    localparam [15:0] aPOSTDEC2 = 16'hFFDD;
    localparam [15:0] aPREINC2  = 16'hFFDC;
    localparam [15:0] aPLUSW2   = 16'hFFDB;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response defaults
    initial begin
        iwb_ack_i = 0;
        iwb_dat_i = 16'h0000;
        dwb_ack_i = 0;
        dwb_dat_i = 8'h00;
        int_i = 2'b00;
        inte_i = 2'b00;
    end

    // Data memory model (for DWB)
    logic [7:0] mem_model [0:4095];

    // Expected internal state tracking
    logic [7:0] expected_wreg;
    logic [7:0] expected_bsr;
    logic [7:0] expected_fsr0l, expected_fsr0h;
    logic [7:0] expected_fsr1l, expected_fsr1h;
    logic [7:0] expected_fsr2l, expected_fsr2h;

    // Task to initialize memory model
    task automatic init_mem();
        for (int i = 0; i < 4096; i++) mem_model[i] = 8'h00;
    endtask

    // Task to handle DWB transactions and update model
    task automatic handle_dwb();
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                // Write to data memory
                mem_model[dwb_adr_o] = dwb_dat_o;
                dwb_ack_i <= 1'b1;
                @(posedge clk_i);
                dwb_ack_i <= 1'b0;
                // Update expected internal registers if address matches
                case (dwb_adr_o)
                    aWREG[11:0]: expected_wreg = dwb_dat_o;
                    aBSR[11:0]:  expected_bsr  = dwb_dat_o;
                    aFSR0L[11:0]: expected_fsr0l = dwb_dat_o;
                    aFSR0H[11:0]: expected_fsr0h = dwb_dat_o;
                    aFSR1L[11:0]: expected_fsr1l = dwb_dat_o;
                    aFSR1H[11:0]: expected_fsr1h = dwb_dat_o;
                    aFSR2L[11:0]: expected_fsr2l = dwb_dat_o;
                    aFSR2H[11:0]: expected_fsr2h = dwb_dat_o;
                endcase
            end else begin
                // Read from data memory
                dwb_dat_i <= mem_model[dwb_adr_o];
                dwb_ack_i <= 1'b1;
                @(posedge clk_i);
                dwb_ack_i <= 1'b0;
                dwb_dat_i <= 8'h00;
            end
        end
    endtask

    // Task to provide instruction and handle bus transactions
    task automatic send_instruction(input [15:0] instr);
        // Wait for IWB strobe
        while (!iwb_stb_o) begin
            handle_dwb();
            @(posedge clk_i);
        end
        iwb_dat_i <= instr;
        iwb_ack_i <= 1'b1;
        @(posedge clk_i);
        iwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
    endtask

    // Task to run several cycles and handle DWB
    task automatic run_cycles(input int n);
        for (int i = 0; i < n; i++) begin
            handle_dwb();
            @(posedge clk_i);
        end
    endtask

    // Task to reset DUT
    task automatic reset_dut();
        rst_i <= 1'b1;
        @(posedge clk_i);
        @(posedge clk_i);
        rst_i <= 1'b0;
        @(posedge clk_i);
    endtask

    // Main test sequence
    initial begin
        clk_i = 0;
        rst_i = 1;
        init_mem();
        expected_wreg = 8'h00;
        expected_bsr  = 8'h00;
        expected_fsr0l = 8'h00; expected_fsr0h = 8'h00;
        expected_fsr1l = 8'h00; expected_fsr1h = 8'h00;
        expected_fsr2l = 8'h00; expected_fsr2h = 8'h00;

        @(posedge clk_i);
        @(posedge clk_i);
        rst_i = 0;

        // After reset, the core will start fetching instructions.
        // We provide a sequence of instructions that exercise operand fetch.
        // The instruction encoding is based on the DUT's internal parameters
        // and typical PIC18-like behavior. If the DUT uses a different
        // encoding, these tests will fail, which is the expected behavior
        // for an incompatible DUT.

        // Test 1: operand_from_literal (MOVLW)
        // MOVLW 0x55
        send_instruction(16'h0E55);
        expected_wreg = 8'h55;
        run_cycles(5);

        // Test 2: operand_from_wreg (MOVWF to a file register)
        // MOVWF 0x20 (access bank)
        send_instruction(16'h6E20);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h020) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: expected DWB address 0x020, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: expected DWB write, got read");
        if (dwb_dat_o != 8'h55) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_wreg: expected DWB data 0x55, got %h", dwb_dat_o);
        mem_model[12'h020] = 8'h55;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 3: operand_from_file (MOVF file, WREG)
        // Set up value in file register 0x30
        send_instruction(16'h0EAA);
        expected_wreg = 8'hAA;
        run_cycles(5);
        send_instruction(16'h6E30);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h030) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] setup: expected DWB address 0x030");
        mem_model[12'h030] = 8'hAA;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // MOVF 0x30, WREG (d=0, a=0)
        send_instruction(16'h5030);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h030) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: expected DWB address 0x030, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b0) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_file: expected DWB read, got write");
        dwb_dat_i <= 8'hAA;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hAA;
        run_cycles(3);

        // Test 4: target_from_file (MOVWF to file register)
        send_instruction(16'h0ECC);
        expected_wreg = 8'hCC;
        run_cycles(5);
        send_instruction(16'h6E50);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h050) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: expected DWB address 0x050, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: expected DWB write");
        if (dwb_dat_o != 8'hCC) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_file: expected data 0xCC, got %h", dwb_dat_o);
        mem_model[12'h050] = 8'hCC;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 5: target_from_wreg (ADDWF file, WREG)
        // Set WREG to 0x10
        send_instruction(16'h0E10);
        expected_wreg = 8'h10;
        run_cycles(5);
        // Set file 0x60 to 0x20
        send_instruction(16'h0E20);
        expected_wreg = 8'h20;
        run_cycles(5);
        send_instruction(16'h6E60);
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'h060] = 8'h20;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        // Set WREG to 0x10 again
        send_instruction(16'h0E10);
        expected_wreg = 8'h10;
        run_cycles(5);
        // ADDWF 0x60, WREG (d=0, a=0)
        send_instruction(16'h2460);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h060) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] target_from_wreg: expected DWB read from 0x060, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h20;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h30;
        run_cycles(3);

        // Test 6: operand_from_mask (BSF file, bit)
        // Set file 0x70 to 0x00
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6E70);
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'h070] = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        // BSF 0x70, 3 (a=0)
        send_instruction(16'h8370);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h070) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: expected DWB read from 0x070, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        while (!dwb_stb_o || !dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h070) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: expected DWB write to 0x070, got %h", dwb_adr_o);
        if (dwb_dat_o != 8'h08) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] operand_from_mask: expected data 0x08, got %h", dwb_dat_o);
        mem_model[12'h070] = 8'h08;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 7: effective_addr_bsr (banked addressing)
        // Set BSR to 0x01
        send_instruction(16'h0E01);
        expected_wreg = 8'h01;
        run_cycles(5);
        send_instruction(16'h6EE0); // BSR at 0xFE0 (access bank)
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'hFE0) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: expected write to BSR (0xFE0), got %h", dwb_adr_o);
        mem_model[12'hFE0] = 8'h01;
        expected_bsr = 8'h01;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // MOVWF with a=1 (banked) to address 0x20. Effective address = 0x100 + 0x20 = 0x120.
        send_instruction(16'h6F20);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h120) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: expected DWB address 0x120, got %h", dwb_adr_o);
        if (dwb_we_o != 1'b1) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsr: expected write");
        mem_model[12'h120] = expected_wreg;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 8: effective_addr_bsa (access bank, a=0)
        // Set BSR back to 0
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6EE0); // BSR
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE0] = 8'h00;
        expected_bsr = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        // MOVF 0x30, WREG (a=0) - should read from 0x030 regardless of BSR.
        send_instruction(16'h5030);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h030) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_bsa: expected DWB address 0x030, got %h", dwb_adr_o);
        dwb_dat_i <= mem_model[12'h030];
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        run_cycles(3);

        // Test 9: effective_addr_lit (literal address from instruction)
        send_instruction(16'h0E77);
        expected_wreg = 8'h77;
        run_cycles(5);
        send_instruction(16'h6E55);
        while (!dwb_stb_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h055) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] effective_addr_lit: expected DWB address 0x055, got %h", dwb_adr_o);
        mem_model[12'h055] = 8'h77;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Test 10: indirect_fsr0
        // Set FSR0 to 0x200
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6EE9); // FSR0L at 0xFE9
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE9] = 8'h00;
        expected_fsr0l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(16'h0E02);
        expected_wreg = 8'h02;
        run_cycles(5);
        send_instruction(16'h6EEA); // FSR0H at 0xFEA
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFEA] = 8'h02;
        expected_fsr0h = 8'h02;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access INDF0 (0xFEF). MOVF INDF0, WREG
        send_instruction(16'h50EF);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h200) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr0: expected DWB address 0x200, got %h", dwb_adr_o);
        dwb_dat_i <= 8'hAB;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hAB;
        run_cycles(3);

        // Test 11: indirect_fsr1
        // Set FSR1 to 0x300
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6EE1); // FSR1L at 0xFE1
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE1] = 8'h00;
        expected_fsr1l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(16'h0E03);
        expected_wreg = 8'h03;
        run_cycles(5);
        send_instruction(16'h6EE2); // FSR1H at 0xFE2
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE2] = 8'h03;
        expected_fsr1h = 8'h03;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access INDF1 (0xFE7). MOVF INDF1, WREG
        send_instruction(16'h50E7);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h300) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr1: expected DWB address 0x300, got %h", dwb_adr_o);
        dwb_dat_i <= 8'hCD;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hCD;
        run_cycles(3);

        // Test 12: indirect_fsr2
        // Set FSR2 to 0x400
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6ED9); // FSR2L at 0xFD9
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFD9] = 8'h00;
        expected_fsr2l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(16'h0E04);
        expected_wreg = 8'h04;
        run_cycles(5);
        send_instruction(16'h6EDA); // FSR2H at 0xFDA
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFDA] = 8'h04;
        expected_fsr2h = 8'h04;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access INDF2 (0xFDF). MOVF INDF2, WREG
        send_instruction(16'h50DF);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h400) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] indirect_fsr2: expected DWB address 0x400, got %h", dwb_adr_o);
        dwb_dat_i <= 8'hEF;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'hEF;
        run_cycles(3);

        // Test 13: preinc_fsr0
        // Set FSR0 to 0x500
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6EE9); // FSR0L
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE9] = 8'h00;
        expected_fsr0l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(16'h0E05);
        expected_wreg = 8'h05;
        run_cycles(5);
        send_instruction(16'h6EEA); // FSR0H
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFEA] = 8'h05;
        expected_fsr0h = 8'h05;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access PREINC0 (0xFEC). MOVF PREINC0, WREG
        send_instruction(16'h50EC);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h501) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] preinc_fsr0: expected DWB address 0x501, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h11;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h11;
        expected_fsr0l = 8'h01;
        expected_fsr0h = 8'h05;
        run_cycles(3);

        // Test 14: postinc_fsr1
        // Set FSR1 to 0x600
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6EE1); // FSR1L
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE1] = 8'h00;
        expected_fsr1l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(16'h0E06);
        expected_wreg = 8'h06;
        run_cycles(5);
        send_instruction(16'h6EE2); // FSR1H
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFE2] = 8'h06;
        expected_fsr1h = 8'h06;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access POSTINC1 (0xFE6). MOVF POSTINC1, WREG
        send_instruction(16'h50E6);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h600) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postinc_fsr1: expected DWB address 0x600, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h22;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h22;
        expected_fsr1l = 8'h01;
        expected_fsr1h = 8'h06;
        run_cycles(3);

        // Test 15: postdec_fsr2
        // Set FSR2 to 0x700
        send_instruction(16'h0E00);
        expected_wreg = 8'h00;
        run_cycles(5);
        send_instruction(16'h6ED9); // FSR2L
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFD9] = 8'h00;
        expected_fsr2l = 8'h00;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);
        send_instruction(16'h0E07);
        expected_wreg = 8'h07;
        run_cycles(5);
        send_instruction(16'h6EDA); // FSR2H
        while (!dwb_stb_o) @(posedge clk_i);
        mem_model[12'hFDA] = 8'h07;
        expected_fsr2h = 8'h07;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        run_cycles(3);

        // Access POSTDEC2 (0xFDD). MOVF POSTDEC2, WREG
        send_instruction(16'h50DD);
        while (!dwb_stb_o || dwb_we_o) @(posedge clk_i);
        if (dwb_adr_o != 12'h700) $fatal(1, "FAIL: [REQ_OPERAND_FETCH] postdec_fsr2: expected DWB address 0x700, got %h", dwb_adr_o);
        dwb_dat_i <= 8'h33;
        dwb_ack_i <= 1'b1;
        @(posedge clk_i);
        dwb_ack_i <= 1'b0;
        dwb_dat_i <= 8'h00;
        expected_wreg = 8'h33;
        expected_fsr2l = 8'hFF;
        expected_fsr2h = 8'h06;
        run_cycles(3);

        // All tests passed
        $display("PASS: [REQ_OPERAND_FETCH]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000000;
        $fatal(1, "FAIL: [REQ_OPERAND_FETCH] Timeout");
    end

endmodule
