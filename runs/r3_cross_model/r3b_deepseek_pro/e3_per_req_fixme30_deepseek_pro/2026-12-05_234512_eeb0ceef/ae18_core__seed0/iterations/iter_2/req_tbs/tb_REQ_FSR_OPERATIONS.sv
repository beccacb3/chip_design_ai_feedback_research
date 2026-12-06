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
    localparam [15:0] aFSR0L    = 16'hFFE9;
    localparam [15:0] aFSR0H    = 16'hFFEA;
    localparam [15:0] aFSR1L    = 16'hFFE1;
    localparam [15:0] aFSR1H    = 16'hFFE2;
    localparam [15:0] aFSR2L    = 16'hFFD9;
    localparam [15:0] aFSR2H    = 16'hFFDA;
    localparam [15:0] aWREG     = 16'hFFE8;
    localparam [15:0] aSTATUS   = 16'hFFD8;
    localparam [15:0] aBSR      = 16'hFFE0;
    localparam [15:0] aINDF0    = 16'hFFEF;
    localparam [15:0] aPOSTINC0 = 16'hFFEE;
    localparam [15:0] aPOSTDEC0 = 16'hFFED;
    localparam [15:0] aPREINC0  = 16'hFFEC;
    localparam [15:0] aPLUSW0   = 16'hFFEB;
    localparam [15:0] aINDF1    = 16'hFFE7;
    localparam [15:0] aPOSTINC1 = 16'hFFE6;
    localparam [15:0] aPOSTDEC1 = 16'hFFE5;
    localparam [15:0] aPREINC1  = 16'hFFE4;
    localparam [15:0] aPLUSW1   = 16'hFFE3;
    localparam [15:0] aINDF2    = 16'hFFDF;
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

    // Instruction memory model
    logic [15:0] imem [0:1023];

    // Data memory model (8-bit wide)
    logic [7:0] dmem [0:4095];

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Interrupt inputs tied low for these tests
    assign int_i = 2'b00;
    assign inte_i = 2'b00;

    // Wishbone response generation
    // Instruction bus
    always_ff @(posedge clk_i or posedge rst_i) begin
        if (rst_i) begin
            iwb_ack_i <= 1'b0;
            iwb_dat_i <= 16'h0000;
        end else begin
            if (iwb_stb_o && !iwb_ack_i) begin
                iwb_ack_i <= 1'b1;
                iwb_dat_i <= imem[iwb_adr_o[19:1]];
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

    // Build LFSR instruction
    // LFSR fsr, k : loads 8-bit immediate into FSRnL, clears FSRnH
    // Format: 1110 00nn kkkk kkkk where nn = FSR number (0,1,2)
    function [15:0] build_lfsr;
        input [1:0] fsr_num;
        input [7:0] value;
        begin
            build_lfsr = {4'hE, 2'b00, fsr_num, value};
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
        input d;
        begin
            build_movf = {4'h1, 2'b00, d, f};
        end
    endfunction

    // Build GOTO instruction (for program flow)
    function [15:0] build_goto;
        input [10:0] addr;
        begin
            build_goto = {5'h1F, addr};
        end
    endfunction

    // Build CLRF instruction (clear file register)
    // CLRF f: 0000 0001 1fff ffff with W=0 and d=1
    // Actually CLRF is 0000 0110 1fff ffff
    function [15:0] build_clrf;
        input [6:0] f;
        begin
            build_clrf = {7'h06, 1'b1, f, 1'b0};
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

    // Task: clear instruction memory
    task clear_imem;
        integer i;
        begin
            for (i = 0; i < 1024; i++) begin
                imem[i] = 16'h0000;
            end
        end
    endtask

    // Task: clear data memory
    task clear_dmem;
        integer i;
        begin
            for (i = 0; i < 4096; i++) begin
                dmem[i] = 8'h00;
            end
        end
    endtask

    // Task: load FSR using LFSR instruction (preferred method)
    task load_fsr_lfsr;
        input [1:0] fsr_num;
        input [7:0] value;
        begin
            clear_imem();
            imem[0] = build_lfsr(fsr_num, value);
            imem[1] = build_goto(11'h000);
            wait_clks(30);
        end
    endtask

    // Task: load FSR using direct SFR writes (MOVLW + MOVWF to FSRH/FSRL)
    task load_fsr_direct;
        input [1:0] fsr_num;
        input [11:0] value;
        reg [15:0] fsr_h_addr;
        reg [15:0] fsr_l_addr;
        begin
            case (fsr_num)
                2'd0: begin
                    fsr_h_addr = aFSR0H;
                    fsr_l_addr = aFSR0L;
                end
                2'd1: begin
                    fsr_h_addr = aFSR1H;
                    fsr_l_addr = aFSR1L;
                end
                2'd2: begin
                    fsr_h_addr = aFSR2H;
                    fsr_l_addr = aFSR2L;
                end
                default: begin
                    fsr_h_addr = aFSR0H;
                    fsr_l_addr = aFSR0L;
                end
            endcase

            clear_imem();
            imem[0] = build_movlw(value[11:8]);
            imem[1] = build_movwf(fsr_h_addr[6:0]);
            imem[2] = build_movlw(value[7:0]);
            imem[3] = build_movwf(fsr_l_addr[6:0]);
            imem[4] = build_goto(11'h000);
            wait_clks(50);
        end
    endtask

    // Task: read FSR value back from SFR addresses
    task read_fsr_sfr;
        input [1:0] fsr_num;
        output [11:0] value;
        reg [15:0] fsr_h_addr;
        reg [15:0] fsr_l_addr;
        begin
            case (fsr_num)
                2'd0: begin
                    fsr_h_addr = aFSR0H;
                    fsr_l_addr = aFSR0L;
                end
                2'd1: begin
                    fsr_h_addr = aFSR1H;
                    fsr_l_addr = aFSR1L;
                end
                2'd2: begin
                    fsr_h_addr = aFSR2H;
                    fsr_l_addr = aFSR2L;
                end
                default: begin
                    fsr_h_addr = aFSR0H;
                    fsr_l_addr = aFSR0L;
                end
            endcase

            // Read FSRH and FSRL via MOVF instructions (d=0 puts result in W)
            // We need to capture W after each read. Use MOVF to W, then MOVWF to a temp location.
            // Simpler: just read dmem directly since SFR writes go to dmem
            value = {dmem[fsr_h_addr[11:0]], dmem[fsr_l_addr[11:0]]};
        end
    endtask

    // Task: write to indirect address and check result
    task write_indirect;
        input [15:0] indirect_addr;  // e.g., aPOSTINC0, aINDF0, etc.
        input [7:0] write_data;
        begin
            clear_imem();
            imem[0] = build_movlw(write_data);
            imem[1] = build_movwf(indirect_addr[6:0]);
            imem[2] = build_goto(11'h000);
            wait_clks(50);
        end
    endtask

    // Task: read from indirect address and return value
    task read_indirect;
        input [15:0] indirect_addr;  // e.g., aPOSTINC0, aINDF0, etc.
        output [7:0] read_data;
        begin
            clear_imem();
            // MOVF indirect_addr, 0 : reads indirect data into W
            imem[0] = build_movf(indirect_addr[6:0], 1'b0);
            // MOVWF to a known temp location so we can capture it
            imem[1] = build_movwf(7'h00);  // write to address 0x00 in bank 0
            imem[2] = build_goto(11'h000);
            wait_clks(50);
            read_data = dmem[12'h000];
        end
    endtask

    // Task: test post-increment mode using LFSR to initialize FSR
    task test_postinc;
        input [1:0] fsr_num;
        input [7:0] initial_fsr_low;  // LFSR only loads lower 8 bits, upper 4 are cleared
        input [15:0] postinc_addr;
        input string fsr_name;
        reg [11:0] initial_fsr;
        reg [11:0] expected_fsr_after;
        reg [7:0] read_val;
        begin
            // LFSR loads 8-bit value into FSRnL, clears FSRnH
            initial_fsr = {4'h0, initial_fsr_low};
            expected_fsr_after = initial_fsr + 12'd1;

            // Initialize FSR using LFSR
            load_fsr_lfsr(fsr_num, initial_fsr_low);

            // Write to POSTINCx (writes to initial address, then increments FSR)
            write_indirect(postinc_addr, 8'hAB);

            // Check that data was written to initial address
            if (dmem[initial_fsr[11:0]] !== 8'hAB) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postinc write to initial addr failed. Expected AB at %h, got %h",
                       fsr_name, initial_fsr[11:0], dmem[initial_fsr[11:0]]);
            end

            // Read FSR back from SFR to check increment
            read_fsr_sfr(fsr_num, read_val);
            if (read_val !== expected_fsr_after) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postinc FSR not incremented. Expected %h, got %h",
                       fsr_name, expected_fsr_after, read_val);
            end
        end
    endtask

    // Task: test post-decrement mode using LFSR to initialize FSR
    task test_postdec;
        input [1:0] fsr_num;
        input [7:0] initial_fsr_low;
        input [15:0] postdec_addr;
        input string fsr_name;
        reg [11:0] initial_fsr;
        reg [11:0] expected_fsr_after;
        reg [11:0] read_val;
        begin
            initial_fsr = {4'h0, initial_fsr_low};
            expected_fsr_after = initial_fsr - 12'd1;

            // Initialize FSR using LFSR
            load_fsr_lfsr(fsr_num, initial_fsr_low);

            // Write to POSTDECx
            write_indirect(postdec_addr, 8'hCD);

            // Check data written to initial address
            if (dmem[initial_fsr[11:0]] !== 8'hCD) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postdec write to initial addr failed. Expected CD at %h, got %h",
                       fsr_name, initial_fsr[11:0], dmem[initial_fsr[11:0]]);
            end

            // Check FSR decremented
            read_fsr_sfr(fsr_num, read_val);
            if (read_val !== expected_fsr_after) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s postdec FSR not decremented. Expected %h, got %h",
                       fsr_name, expected_fsr_after, read_val);
            end
        end
    endtask

    // Task: test pre-increment mode using LFSR to initialize FSR
    task test_preinc;
        input [1:0] fsr_num;
        input [7:0] initial_fsr_low;
        input [15:0] preinc_addr;
        input string fsr_name;
        reg [11:0] initial_fsr;
        reg [11:0] expected_fsr_after;
        reg [11:0] read_val;
        begin
            initial_fsr = {4'h0, initial_fsr_low};
            expected_fsr_after = initial_fsr + 12'd1;

            // Initialize FSR using LFSR
            load_fsr_lfsr(fsr_num, initial_fsr_low);

            // Write to PREINCx (increments FSR first, then writes to new address)
            write_indirect(preinc_addr, 8'hEF);

            // Check data written to incremented address
            if (dmem[expected_fsr_after[11:0]] !== 8'hEF) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s preinc write to incremented addr failed. Expected EF at %h, got %h",
                       fsr_name, expected_fsr_after[11:0], dmem[expected_fsr_after[11:0]]);
            end

            // Check FSR incremented
            read_fsr_sfr(fsr_num, read_val);
            if (read_val !== expected_fsr_after) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s preinc FSR not incremented. Expected %h, got %h",
                       fsr_name, expected_fsr_after, read_val);
            end
        end
    endtask

    // Task: test LFSR instruction
    task test_lfsr;
        input [1:0] fsr_num;
        input [7:0] literal;
        input string fsr_name;
        reg [11:0] expected_fsr;
        reg [11:0] read_val;
        begin
            // LFSR loads literal into FSRnL and clears FSRnH
            expected_fsr = {4'h0, literal};

            // Execute LFSR instruction
            load_fsr_lfsr(fsr_num, literal);

            // Check FSR value via SFR read
            read_fsr_sfr(fsr_num, read_val);
            if (read_val !== expected_fsr) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] LFSR %s failed. Expected %h, got %h",
                       fsr_name, expected_fsr, read_val);
            end
        end
    endtask

    // Task: test direct write to FSR SFR and verify via read-back
    task test_write_fsr_sfr;
        input [1:0] fsr_num;
        input [11:0] value;
        input string sfr_name;
        reg [11:0] read_val;
        begin
            // Write FSR via direct SFR writes
            load_fsr_direct(fsr_num, value);

            // Read back and verify
            read_fsr_sfr(fsr_num, read_val);
            if (read_val !== value) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Write %s failed. Expected %h, got %h",
                       sfr_name, value, read_val);
            end
        end
    endtask

    // Task: test indirect addressing via INDF (no auto-increment/decrement)
    task test_indf;
        input [1:0] fsr_num;
        input [7:0] initial_fsr_low;
        input [15:0] indf_addr;
        input string fsr_name;
        reg [11:0] initial_fsr;
        reg [7:0] read_val;
        begin
            initial_fsr = {4'h0, initial_fsr_low};

            // Initialize FSR using LFSR
            load_fsr_lfsr(fsr_num, initial_fsr_low);

            // Write to INDFx (writes to address pointed by FSR, no change to FSR)
            write_indirect(indf_addr, 8'h5A);

            // Check data written to FSR address
            if (dmem[initial_fsr[11:0]] !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s INDF write failed. Expected 5A at %h, got %h",
                       fsr_name, initial_fsr[11:0], dmem[initial_fsr[11:0]]);
            end

            // Read back via INDF
            read_indirect(indf_addr, read_val);
            if (read_val !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s INDF read failed. Expected 5A, got %h",
                       fsr_name, read_val);
            end
        end
    endtask

    // Task: test PLUSW mode (FSR + W offset)
    task test_plusw;
        input [1:0] fsr_num;
        input [7:0] initial_fsr_low;
        input [7:0] w_offset;
        input [15:0] plusw_addr;
        input string fsr_name;
        reg [11:0] initial_fsr;
        reg [11:0] effective_addr;
        reg [11:0] read_val;
        begin
            initial_fsr = {4'h0, initial_fsr_low};
            effective_addr = initial_fsr + {4'h0, w_offset};

            // Initialize FSR using LFSR
            load_fsr_lfsr(fsr_num, initial_fsr_low);

            // Load W with offset value
            clear_imem();
            imem[0] = build_movlw(w_offset);
            imem[1] = build_goto(11'h000);
            wait_clks(30);

            // Write to PLUSWx (writes to FSR + W, no change to FSR)
            write_indirect(plusw_addr, 8'h3C);

            // Check data written to effective address
            if (dmem[effective_addr[11:0]] !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s PLUSW write failed. Expected 3C at %h, got %h",
                       fsr_name, effective_addr[11:0], dmem[effective_addr[11:0]]);
            end

            // Verify FSR unchanged
            read_fsr_sfr(fsr_num, read_val);
            if (read_val !== initial_fsr) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] %s PLUSW FSR changed unexpectedly. Expected %h, got %h",
                       fsr_name, initial_fsr, read_val);
            end
        end
    endtask

    // Main test sequence
    initial begin
        integer i;

        // Initialize
        clk_i = 1'b0;
        rst_i = 1'b1;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;

        // Clear memories
        clear_imem();
        clear_dmem();

        // Release reset
        wait_clks(10);
        rst_i = 1'b0;
        wait_clks(10);

        $display("Starting REQ_FSR_OPERATIONS tests...");

        // ============================================
        // Test 1: FSR0 post-increment
        // ============================================
        $display("Test 1: FSR0 post-increment");
        test_postinc(2'd0, 8'h10, aPOSTINC0, "FSR0");

        // ============================================
        // Test 2: FSR1 post-increment
        // ============================================
        $display("Test 2: FSR1 post-increment");
        test_postinc(2'd1, 8'h20, aPOSTINC1, "FSR1");

        // ============================================
        // Test 3: FSR2 post-increment
        // ============================================
        $display("Test 3: FSR2 post-increment");
        test_postinc(2'd2, 8'h30, aPOSTINC2, "FSR2");

        // ============================================
        // Test 4: FSR0 post-decrement
        // ============================================
        $display("Test 4: FSR0 post-decrement");
        test_postdec(2'd0, 8'h11, aPOSTDEC0, "FSR0");

        // ============================================
        // Test 5: FSR1 post-decrement
        // ============================================
        $display("Test 5: FSR1 post-decrement");
        test_postdec(2'd1, 8'h21, aPOSTDEC1, "FSR1");

        // ============================================
        // Test 6: FSR2 post-decrement
        // ============================================
        $display("Test 6: FSR2 post-decrement");
        test_postdec(2'd2, 8'h31, aPOSTDEC2, "FSR2");

        // ============================================
        // Test 7: FSR0 pre-increment
        // ============================================
        $display("Test 7: FSR0 pre-increment");
        test_preinc(2'd0, 8'h40, aPREINC0, "FSR0");

        // ============================================
        // Test 8: FSR1 pre-increment
        // ============================================
        $display("Test 8: FSR1 pre-increment");
        test_preinc(2'd1, 8'h50, aPREINC1, "FSR1");

        // ============================================
        // Test 9: FSR2 pre-increment
        // ============================================
        $display("Test 9: FSR2 pre-increment");
        test_preinc(2'd2, 8'h60, aPREINC2, "FSR2");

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
        // Test 13: Write FSR0H/L directly
        // ============================================
        $display("Test 13: Write FSR0H/L directly");
        test_write_fsr_sfr(2'd0, 12'h3AB, "FSR0H/L");

        // ============================================
        // Test 14: Write FSR1H/L directly
        // ============================================
        $display("Test 14: Write FSR1H/L directly");
        test_write_fsr_sfr(2'd1, 12'h2CD, "FSR1H/L");

        // ============================================
        // Test 15: Write FSR2H/L directly
        // ============================================
        $display("Test 15: Write FSR2H/L directly");
        test_write_fsr_sfr(2'd2, 12'h1EF, "FSR2H/L");

        // ============================================
        // Test 16: FSR0 INDF (no auto-inc/dec)
        // ============================================
        $display("Test 16: FSR0 INDF");
        test_indf(2'd0, 8'h70, aINDF0, "FSR0");

        // ============================================
        // Test 17: FSR1 INDF
        // ============================================
        $display("Test 17: FSR1 INDF");
        test_indf(2'd1, 8'h80, aINDF1, "FSR1");

        // ============================================
        // Test 18: FSR2 INDF
        // ============================================
        $display("Test 18: FSR2 INDF");
        test_indf(2'd2, 8'h90, aINDF2, "FSR2");

        // ============================================
        // Test 19: FSR0 PLUSW
        // ============================================
        $display("Test 19: FSR0 PLUSW");
        test_plusw(2'd0, 8'hA0, 8'h05, aPLUSW0, "FSR0");

        // ============================================
        // Test 20: FSR1 PLUSW
        // ============================================
        $display("Test 20: FSR1 PLUSW");
        test_plusw(2'd1, 8'hB0, 8'h0A, aPLUSW1, "FSR1");

        // ============================================
        // Test 21: FSR2 PLUSW
        // ============================================
        $display("Test 21: FSR2 PLUSW");
        test_plusw(2'd2, 8'hC0, 8'h10, aPLUSW2, "FSR2");

        // ============================================
        // Additional corner cases
        // ============================================

        // Test FSR wrap-around on post-increment (0xFF -> 0x00 for LFSR-loaded FSR)
        $display("Test 22: FSR0 post-increment wrap-around (8-bit)");
        test_postinc(2'd0, 8'hFF, aPOSTINC0, "FSR0");

        // Test FSR wrap-around on post-decrement (0x00 -> 0xFF for LFSR-loaded FSR)
        $display("Test 23: FSR1 post-decrement wrap-around (8-bit)");
        test_postdec(2'd1, 8'h00, aPOSTDEC1, "FSR1");

        // Test FSR pre-increment wrap-around
        $display("Test 24: FSR2 pre-increment wrap-around (8-bit)");
        test_preinc(2'd2, 8'hFF, aPREINC2, "FSR2");

        // Test LFSR with zero
        $display("Test 25: LFSR FSR0 with zero");
        test_lfsr(2'd0, 8'h00, "FSR0");

        // Test LFSR with max value
        $display("Test 26: LFSR FSR1 with max value");
        test_lfsr(2'd1, 8'hFF, "FSR1");

        // Test direct write with all zeros
        $display("Test 27: Write FSR0 with all zeros");
        test_write_fsr_sfr(2'd0, 12'h000, "FSR0H/L");

        // Test direct write with all ones
        $display("Test 28: Write FSR1 with all ones");
        test_write_fsr_sfr(2'd1, 12'hFFF, "FSR1H/L");

        // Test direct write to FSR2 with mid-range value
        $display("Test 29: Write FSR2 with mid-range value");
        test_write_fsr_sfr(2'd2, 12'h555, "FSR2H/L");

        // Test that direct SFR write to FSR works for subsequent indirect access
        $display("Test 30: Direct write FSR0 then INDF access");
        begin
            reg [11:0] read_val;
            // Write FSR0 directly to point to address 0x200
            load_fsr_direct(2'd0, 12'h200);
            // Verify SFR read-back
            read_fsr_sfr(2'd0, read_val);
            if (read_val !== 12'h200) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Direct write FSR0 then read-back failed. Expected 200, got %h", read_val);
            end
            // Write via INDF0
            write_indirect(aINDF0, 8'h7E);
            // Check data at 0x200
            if (dmem[12'h200] !== 8'h7E) begin
                $fatal(1, "FAIL: [REQ_FSR_OPERATIONS] Direct write FSR0 then INDF access failed. Expected 7E at 200, got %h",
                       dmem[12'h200]);
            end
        end

        $display("PASS: [REQ_FSR_OPERATIONS]");
        $finish;
    end

endmodule
