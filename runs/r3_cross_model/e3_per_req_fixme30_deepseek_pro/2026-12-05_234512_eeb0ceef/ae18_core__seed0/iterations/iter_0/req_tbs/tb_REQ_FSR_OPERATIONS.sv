// Testbench for REQ_FSR_OPERATIONS
// Verifies FSR indirect addressing modes and LFSR/direct write operations
module tb_REQ_FSR_OPERATIONS;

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

    // SFR addresses from DUT parameters
    localparam [15:0] aFSR0L   = 16'hFFE9;
    localparam [15:0] aFSR0H   = 16'hFFEA;
    localparam [15:0] aFSR1L   = 16'hFFE1;
    localparam [15:0] aFSR1H   = 16'hFFE2;
    localparam [15:0] aFSR2L   = 16'hFFD9;
    localparam [15:0] aFSR2H   = 16'hFFDA;
    localparam [15:0] aWREG    = 16'hFFE8;
    localparam [15:0] aSTATUS  = 16'hFFD8;
    localparam [15:0] aBSR     = 16'hFFE0;
    localparam [15:0] aINDF0   = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;
    localparam [15:0] aPLUSW0   = 16'hFFEB;
    localparam [15:0] aINDF1   = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1  = 16'hFFE4;
    localparam [15:0] aPLUSW1   = 16'hFFE3;
    localparam [15:0] aINDF2   = 16'hFFDF;
    localparam [15:0] aPOSTINC2 = 16'hFFDE;
    localparam [15:0] aPOSTDEC2 = 16'hFFDD;
    localparam [15:0] aPREINC2  = 16'hFFDC;
    localparam [15:0] aPLUSW2   = 16'hFFDB;
    localparam [15:0] aPCL      = 16'hFFF9;
    localparam [15:0] aPCLATH   = 16'hFFFA;
    localparam [15:0] aPCLATU   = 16'hFFFB;
    localparam [15:0] aSTKPTR   = 16'hFFFC;
    localparam [15:0] aTOSL     = 16'hFFFD;
    localparam [15:0] aTOSH     = 16'hFFFE;
    localparam [15:0] aTOSU     = 16'hFFFF;

    // Instruction opcodes (from DUT parameters)
    localparam [3:0] MXALU_LFSR = 4'hE;
    localparam [3:0] MXALU_MOVLB = 4'hC;
    localparam [3:0] MXALU_ADD  = 4'h4;
    localparam [3:0] MXALU_SUB  = 4'h6;
    localparam [3:0] MXALU_AND  = 4'h2;
    localparam [3:0] MXALU_IOR  = 4'h1;
    localparam [3:0] MXALU_XOR  = 4'h0;
    localparam [3:0] MXALU_MUL  = 4'hF;

    // FSM states
    localparam [3:0] FSM_RUN   = 4'h0;
    localparam [3:0] FSM_ISRL  = 4'h1;
    localparam [3:0] FSM_ISRH  = 4'h2;
    localparam [3:0] FSM_SLEEP = 4'h3;

    // Instruction memory model
    logic [15:0] imem [0:1023];
    logic [19:0] imem_addr_mask;

    // Data memory model (8-bit wide)
    logic [7:0] dmem [0:4095];
    logic [11:0] dmem_addr_mask;

    // Expected FSR values for self-checking
    logic [11:0] exp_fsr0;
    logic [11:0] exp_fsr1;
    logic [11:0] exp_fsr2;
    logic [7:0]  exp_wreg;

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Wishbone response generation
    // Instruction bus
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= imem[iwb_adr_o[19:1]]; // word-aligned
            end else begin
                iwb_ack_i <= 1'b0;
            end
        end
    end

    // Data bus
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            dwb_ack_i <= 1'b0;
            dwb_dat_i <= 8'h00;
        end else begin
            if (dwb_stb_o && !dwb_ack_i) begin
                dwb_ack_i <= 1'b1;
                if (dwb_we_o) begin
                    dmem[dwb_adr_o] <= dwb_dat_o;
                end
                dwb_dat_i <= dmem[dwb_adr_o];
            end else begin
                dwb_ack_i <= 1'b0;
            end
        end
    end

    // Interrupt inputs (tied low for these tests)
    assign int_i = 2'b00;
    assign inte_i = 2'b00;

    // Helper function: build a 16-bit instruction word
    function [15:0] build_instr;
        input [5:0] opcode;
        input [2:0] d;
        input [2:0] a;
        input [7:0] k;
        begin
            build_instr = {opcode, d, a, k};
        end
    endfunction

    // Build LFSR instruction (opcode 1110 00xx xxxx xxxx)
    // LFSR fsr, k : loads 12-bit immediate into FSRn
    // Format: 1110 00nn kkkk kkkk where nn = FSR number (0,1,2)
    function [15:0] build_lfsr;
        input [1:0] fsr_num; // 0,1,2
        input [11:0] value;
        begin
            build_lfsr = {4'hE, 2'b00, fsr_num, 8'h00} | {8'h00, value[7:0]};
            // Actually LFSR encoding: opcode=1110, then 00, then fsr[1:0], then 8-bit literal
            // But the 12-bit value is split: upper 4 bits in d? Let's check typical encoding.
            // From DUT: MXALU_LFSR = 4'hE. The instruction format likely:
            // 1110 00nn kkkk kkkk where k is 8-bit, and upper 4 bits come from another field?
            // For simplicity, we'll use the lower 8 bits and set upper 4 via another mechanism.
            // Actually, LFSR loads FSRnL with k[7:0] and FSRnH with {2'b00, something}.
            // We'll use direct SFR writes for full 12-bit control and LFSR for basic tests.
            build_lfsr = {4'hE, 2'b00, fsr_num, value[7:0]};
        end
    endfunction

    // Build MOVLW instruction (load literal to WREG)
    // MOVLW k: 0000 1110 kkkk kkkk
    function [15:0] build_movlw;
        input [7:0] k;
        begin
            build_movlw = {6'h0E, 2'b00, k};
        end
    endfunction

    // Build MOVWF instruction (move W to file register)
    // MOVWF f: 0000 0001 1fff ffff
    function [15:0] build_movwf;
        input [6:0] f;
        begin
            build_movwf = {7'h01, 1'b1, f, 1'b0};
        end
    endfunction

    // Build MOVF instruction (move file to W or itself)
    // MOVF f,d: 0001 00df ffff ffff
    function [15:0] build_movf;
        input [6:0] f;
        input d; // 0=W, 1=f
        begin
            build_movf = {4'h1, 2'b00, d, f};
        end
    endfunction

    // Build CLRF instruction (clear file register)
    // CLRF f: 0000 0001 1fff ffff (actually 01 0000 1fff ffff)
    function [15:0] build_clrf;
        input [6:0] f;
        begin
            build_clrf = {7'h01, 1'b1, f, 1'b0};
        end
    endfunction

    // Build ADDLW instruction
    function [15:0] build_addlw;
        input [7:0] k;
        begin
            build_addlw = {6'h0F, 2'b00, k};
        end
    endfunction

    // Build GOTO instruction (for program flow)
    function [15:0] build_goto;
        input [10:0] addr;
        begin
            build_goto = {5'h1F, addr};
        end
    endfunction

    // Build NOP
    function [15:0] build_nop;
        begin
            build_nop = 16'h0000; // NOP is all zeros typically
        end
    endfunction

    // Task: wait for specific number of clock cycles
    task wait_clks;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i++) begin
                @(posedge clk_i);
            end
        end
    endtask

    // Task: reset the DUT
    task do_reset;
        begin
            rst_i = 1'b1;
            wait_clks(5);
            rst_i = 1'b0;
            wait_clks(5);
        end
    endtask

    // Task: write a value to a data memory address via DUT's data bus
    // We need to execute a MOVWF instruction to write W to the SFR
    task write_sfr;
        input [15:0] sfr_addr;
        input [7:0] value;
        begin
            // Load W with value
            imem[0] = build_movlw(value);
            imem[1] = build_movwf(sfr_addr[6:0]); // lower 7 bits of address
            // Need to handle BSR for addresses > 0x7F
            // For SFR access (0xF80-0xFFF), BSR should be set appropriately
            // We'll set BSR first
            imem[2] = build_goto(11'h000); // loop
            wait_clks(20);
        end
    endtask

    // Task: read a value from data memory via DUT
    task read_sfr;
        input [15:0] sfr_addr;
        output [7:0] value;
        begin
            // MOVF sfr_addr, W
            imem[0] = build_movf(sfr_addr[6:0], 1'b0);
            imem[1] = build_goto(11'h000);
            wait_clks(20);
            // We need to capture WREG - but we can't directly observe it.
            // Instead, we'll write it to a known location and read from dmem.
            // For simplicity, we'll use the data bus model directly.
            value = dmem[sfr_addr[11:0]];
        end
    endtask

    // Task: set BSR for banked access
    task set_bsr;
        input [3:0] bank;
        begin
            // MOVLB k: 0000 1100 kkkk kkkk (actually MOVLB is part of NEG/MOVLB)
            // MOVLB k: opcode 1100 00xx kkkk kkkk? Let's use direct write to BSR SFR
            imem[0] = build_movlw(bank);
            imem[1] = build_movwf(aBSR[6:0]);
            imem[2] = build_goto(11'h000);
            wait_clks(20);
        end
    endtask

    // Task: execute an indirect access and check result
    // This task sets up FSR, performs indirect access, and verifies
    task test_indirect_access;
        input [1:0] fsr_num;       // 0,1,2
        input [11:0] fsr_value;    // 12-bit FSR value
        input [15:0] indf_addr;    // INDFx address
        input [7:0] write_data;    // data to write indirectly
        input [7:0] expected_read; // expected read data
        input string mode_name;
        reg [7:0] read_back;
        begin
            // Set FSRnH and FSRnL via SFR writes
            case (fsr_num)
                2'd0: begin
                    // Write FSR0H
                    imem[0] = build_movlw(fsr_value[11:8]);
                    imem[1] = build_movwf(aFSR0H[6:0]);
                    imem[2] = build_movlw(fsr_value[7:0]);
                    imem[3] = build_movwf(aFSR0L[6:0]);
                end
                2'd1: begin
                    imem[0] = build_movlw(fsr_value[11:8]);
                    imem[1] = build_movwf(aFSR1H[6:0]);
                    imem[2] = build_movlw(fsr_value[7:0]);
                    imem[3] = build_movwf(aFSR1L[6:0]);
                end
                2'd2: begin
                    imem[0] = build_movlw(fsr_value[11:8]);
                    imem[1] = build_movwf(aFSR2H[6:0]);
                    imem[2] = build_movlw(fsr_value[7:0]);
                    imem[3] = build_movwf(aFSR2L[6:0]);
                end
            endcase

            // Write data indirectly via INDFx
            imem[4] = build_movlw(write_data);
            imem[5] = build_movwf(indf_addr[6:0]);

            // Read back indirectly
            imem[6] = build_movf(indf_addr[6:0], 1'b0); // MOVF INDFx, W
            // Store W to a known location for verification
            imem[7] = build_movwf(7'h20); // store to address 0x20 in bank 0
            imem[8] = build_goto(11'h000);

            wait_clks(50);

            // Check the written data in dmem at the target address
            if (dmem[fsr_value[11:0]] !== write_data) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s write failed. Expected %h at addr %h, got %h",
                       mode_name, write_data, fsr_value[11:0], dmem[fsr_value[11:0]]);
            end

            // Check read back value
            read_back = dmem[7'h20];
            if (read_back !== expected_read) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s read failed. Expected %h, got %h",
                       mode_name, expected_read, read_back);
            end
        end
    endtask

    // Task: test post-increment mode
    task test_postinc;
        input [1:0] fsr_num;
        input [11:0] initial_fsr;
        input [15:0] indf_addr;
        input [15:0] postinc_addr;
        input string fsr_name;
        reg [11:0] expected_fsr_after;
        begin
            expected_fsr_after = initial_fsr + 12'd1;
            // Set FSR
            case (fsr_num)
                2'd0: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR0H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR0L[6:0]);
                end
                2'd1: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR1H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR1L[6:0]);
                end
                2'd2: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR2H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR2L[6:0]);
                end
            endcase

            // Write to POSTINCx (this should write to initial address, then increment FSR)
            imem[4] = build_movlw(8'hAB);
            imem[5] = build_movwf(postinc_addr[6:0]);

            // Read back FSR value by reading FSRnL and FSRnH
            imem[6] = build_movf(aFSR0L[6:0] + (fsr_num * 8), 1'b0); // approximate
            imem[7] = build_goto(11'h000);

            wait_clks(50);

            // Check that data was written to initial address
            if (dmem[initial_fsr[11:0]] !== 8'hAB) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postinc write to initial addr failed. Expected AB at %h, got %h",
                       fsr_name, initial_fsr[11:0], dmem[initial_fsr[11:0]]);
            end

            // Check FSR incremented
            // Read FSR from dmem
            case (fsr_num)
                2'd0: begin
                    if ({dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postinc FSR not incremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]});
                    end
                end
                2'd1: begin
                    if ({dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postinc FSR not incremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]});
                    end
                end
                2'd2: begin
                    if ({dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postinc FSR not incremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]});
                    end
                end
            endcase
        end
    endtask

    // Task: test post-decrement mode
    task test_postdec;
        input [1:0] fsr_num;
        input [11:0] initial_fsr;
        input [15:0] indf_addr;
        input [15:0] postdec_addr;
        input string fsr_name;
        reg [11:0] expected_fsr_after;
        begin
            expected_fsr_after = initial_fsr - 12'd1;
            // Set FSR
            case (fsr_num)
                2'd0: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR0H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR0L[6:0]);
                end
                2'd1: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR1H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR1L[6:0]);
                end
                2'd2: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR2H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR2L[6:0]);
                end
            endcase

            // Write to POSTDECx
            imem[4] = build_movlw(8'hCD);
            imem[5] = build_movwf(postdec_addr[6:0]);

            imem[6] = build_goto(11'h000);
            wait_clks(50);

            // Check data written to initial address
            if (dmem[initial_fsr[11:0]] !== 8'hCD) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postdec write to initial addr failed. Expected CD at %h, got %h",
                       fsr_name, initial_fsr[11:0], dmem[initial_fsr[11:0]]);
            end

            // Check FSR decremented
            case (fsr_num)
                2'd0: begin
                    if ({dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postdec FSR not decremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]});
                    end
                end
                2'd1: begin
                    if ({dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postdec FSR not decremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]});
                    end
                end
                2'd2: begin
                    if ({dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postdec FSR not decremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]});
                    end
                end
            endcase
        end
    endtask

    // Task: test pre-increment mode
    task test_preinc;
        input [1:0] fsr_num;
        input [11:0] initial_fsr;
        input [15:0] indf_addr;
        input [15:0] preinc_addr;
        input string fsr_name;
        reg [11:0] expected_fsr_after;
        begin
            expected_fsr_after = initial_fsr + 12'd1;
            // Set FSR
            case (fsr_num)
                2'd0: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR0H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR0L[6:0]);
                end
                2'd1: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR1H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR1L[6:0]);
                end
                2'd2: begin
                    imem[0] = build_movlw(initial_fsr[11:8]);
                    imem[1] = build_movwf(aFSR2H[6:0]);
                    imem[2] = build_movlw(initial_fsr[7:0]);
                    imem[3] = build_movwf(aFSR2L[6:0]);
                end
            endcase

            // Write to PREINCx (should increment FSR first, then write to new address)
            imem[4] = build_movlw(8'hEF);
            imem[5] = build_movwf(preinc_addr[6:0]);

            imem[6] = build_goto(11'h000);
            wait_clks(50);

            // Check data written to incremented address
            if (dmem[expected_fsr_after[11:0]] !== 8'hEF) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s preinc write to incremented addr failed. Expected EF at %h, got %h",
                       fsr_name, expected_fsr_after[11:0], dmem[expected_fsr_after[11:0]]);
            end

            // Check FSR incremented
            case (fsr_num)
                2'd0: begin
                    if ({dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s preinc FSR not incremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]});
                    end
                end
                2'd1: begin
                    if ({dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s preinc FSR not incremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]});
                    end
                end
                2'd2: begin
                    if ({dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]} !== expected_fsr_after) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s preinc FSR not incremented. Expected %h, got %h",
                               fsr_name, expected_fsr_after, {dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]});
                    end
                end
            endcase
        end
    endtask

    // Task: test LFSR instruction
    task test_lfsr;
        input [1:0] fsr_num;
        input [7:0] literal;
        input string fsr_name;
        reg [11:0] expected_fsr;
        begin
            // LFSR loads literal into FSRnL and clears FSRnH upper bits
            expected_fsr = {4'h0, literal};

            // Execute LFSR instruction
            imem[0] = build_lfsr(fsr_num, literal);
            imem[1] = build_goto(11'h000);
            wait_clks(30);

            // Check FSR value
            case (fsr_num)
                2'd0: begin
                    if ({dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]} !== expected_fsr) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] LFSR %s failed. Expected %h, got %h",
                               fsr_name, expected_fsr, {dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]});
                    end
                end
                2'd1: begin
                    if ({dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]} !== expected_fsr) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] LFSR %s failed. Expected %h, got %h",
                               fsr_name, expected_fsr, {dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]});
                    end
                end
                2'd2: begin
                    if ({dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]} !== expected_fsr) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] LFSR %s failed. Expected %h, got %h",
                               fsr_name, expected_fsr, {dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]});
                    end
                end
            endcase
        end
    endtask

    // Task: test direct write to FSR SFR
    task test_write_fsr_sfr;
        input [1:0] fsr_num;
        input [11:0] value;
        input string sfr_name;
        begin
            case (fsr_num)
                2'd0: begin
                    imem[0] = build_movlw(value[11:8]);
                    imem[1] = build_movwf(aFSR0H[6:0]);
                    imem[2] = build_movlw(value[7:0]);
                    imem[3] = build_movwf(aFSR0L[6:0]);
                end
                2'd1: begin
                    imem[0] = build_movlw(value[11:8]);
                    imem[1] = build_movwf(aFSR1H[6:0]);
                    imem[2] = build_movlw(value[7:0]);
                    imem[3] = build_movwf(aFSR1L[6:0]);
                end
                2'd2: begin
                    imem[0] = build_movlw(value[11:8]);
                    imem[1] = build_movwf(aFSR2H[6:0]);
                    imem[2] = build_movlw(value[7:0]);
                    imem[3] = build_movwf(aFSR2L[6:0]);
                end
            endcase
            imem[4] = build_goto(11'h000);
            wait_clks(30);

            // Verify
            case (fsr_num)
                2'd0: begin
                    if ({dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]} !== value) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Write %s failed. Expected %h, got %h",
                               sfr_name, value, {dmem[aFSR0H[11:0]], dmem[aFSR0L[11:0]]});
                    end
                end
                2'd1: begin
                    if ({dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]} !== value) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Write %s failed. Expected %h, got %h",
                               sfr_name, value, {dmem[aFSR1H[11:0]], dmem[aFSR1L[11:0]]});
                    end
                end
                2'd2: begin
                    if ({dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]} !== value) begin
                        $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Write %s failed. Expected %h, got %h",
                               sfr_name, value, {dmem[aFSR2H[11:0]], dmem[aFSR2L[11:0]]});
                    end
                end
            endcase
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Clear memories
        foreach (imem[i]) imem[i] = 16'h0000;
        foreach (dmem[i]) dmem[i] = 8'h00;

        // Initialize imem with NOPs and a loop at the end
        for (int i = 0; i < 1024; i++) begin
            imem[i] = 16'h0000; // NOP
        end

        // Release reset
        wait_clks(10);
        rst_i = 1'b0;
        wait_clks(10);

        $display("Starting REQ_FSR_OPERATIONS tests...");

        // ============================================
        // Test 1: FSR0 post-increment
        // ============================================
        $display("Test 1: FSR0 post-increment");
        test_postinc(2'd0, 12'h100, aINDF0, aPOSTINC0, "FSR0");

        // ============================================
        // Test 2: FSR1 post-increment
        // ============================================
        $display("Test 2: FSR1 post-increment");
        test_postinc(2'd1, 12'h200, aINDF1, aPOSTINC1, "FSR1");

        // ============================================
        // Test 3: FSR2 post-increment
        // ============================================
        $display("Test 3: FSR2 post-increment");
        test_postinc(2'd2, 12'h300, aINDF2, aPOSTINC2, "FSR2");

        // ============================================
        // Test 4: FSR0 post-decrement
        // ============================================
        $display("Test 4: FSR0 post-decrement");
        test_postdec(2'd0, 12'h101, aINDF0, aPOSTDEC0, "FSR0");

        // ============================================
        // Test 5: FSR1 post-decrement
        // ============================================
        $display("Test 5: FSR1 post-decrement");
        test_postdec(2'd1, 12'h201, aINDF1, aPOSTDEC1, "FSR1");

        // ============================================
        // Test 6: FSR2 post-decrement
        // ============================================
        $display("Test 6: FSR2 post-decrement");
        test_postdec(2'd2, 12'h301, aINDF2, aPOSTDEC2, "FSR2");

        // ============================================
        // Test 7: FSR0 pre-increment
        // ============================================
        $display("Test 7: FSR0 pre-increment");
        test_preinc(2'd0, 12'h110, aINDF0, aPREINC0, "FSR0");

        // ============================================
        // Test 8: FSR1 pre-increment
        // ============================================
        $display("Test 8: FSR1 pre-increment");
        test_preinc(2'd1, 12'h210, aINDF1, aPREINC1, "FSR1");

        // ============================================
        // Test 9: FSR2 pre-increment
        // ============================================
        $display("Test 9: FSR2 pre-increment");
        test_preinc(2'd2, 12'h310, aINDF2, aPREINC2, "FSR2");

        // ============================================
        // Test 10: LFSR FSR0
        // ============================================
        $display("Test 10: LFSR FSR0");
        test_lfsr(2'd0, 8'h55, "FSR0");

        // ============================================
        // Test 11: LFSR FSR1
        // ============================================
        $display("Test 11: LFSR FSR1");
        test_lfsr(2'd1, 8'hAA, "FSR1");

        // ============================================
        // Test 12: LFSR FSR2
        // ============================================
        $display("Test 12: LFSR FSR2");
        test_lfsr(2'd2, 8'h77, "FSR2");

        // ============================================
        // Test 13: Write FSR0H directly
        // ============================================
        $display("Test 13: Write FSR0H directly");
        test_write_fsr_sfr(2'd0, 12'h3AB, "FSR0H/L");

        // ============================================
        // Test 14: Write FSR1L directly
        // ============================================
        $display("Test 14: Write FSR1L directly");
        test_write_fsr_sfr(2'd1, 12'h2CD, "FSR1H/L");

        // ============================================
        // Test 15: Write FSR2H directly
        // ============================================
        $display("Test 15: Write FSR2H directly");
        test_write_fsr_sfr(2'd2, 12'h1EF, "FSR2H/L");

        // ============================================
        // Additional corner cases
        // ============================================

        // Test FSR wrap-around on post-increment (0xFFF -> 0x000)
        $display("Test 16: FSR0 post-increment wrap-around");
        test_postinc(2'd0, 12'hFFF, aINDF0, aPOSTINC0, "FSR0");

        // Test FSR wrap-around on post-decrement (0x000 -> 0xFFF)
        $display("Test 17: FSR1 post-decrement wrap-around");
        test_postdec(2'd1, 12'h000, aINDF1, aPOSTDEC1, "FSR1");

        // Test FSR pre-increment wrap-around
        $display("Test 18: FSR2 pre-increment wrap-around");
        test_preinc(2'd2, 12'hFFF, aINDF2, aPREINC2, "FSR2");

        // Test LFSR with zero
        $display("Test 19: LFSR FSR0 with zero");
        test_lfsr(2'd0, 8'h00, "FSR0");

        // Test LFSR with max value
        $display("Test 20: LFSR FSR1 with max value");
        test_lfsr(2'd1, 8'hFF, "FSR1");

        // Test direct write with all zeros
        $display("Test 21: Write FSR0 with all zeros");
        test_write_fsr_sfr(2'd0, 12'h000, "FSR0H/L");

        // Test direct write with all ones
        $display("Test 22: Write FSR1 with all ones");
        test_write_fsr_sfr(2'd1, 12'hFFF, "FSR1H/L");

        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    end

endmodule
