// Testbench for REQ_DATA_MEMORY_WRITE
// Verifies that the core writes results to data memory or special function
// registers via the data Wishbone bus. Covers write_to_file, write_to_wreg,
// write_to_ext, and data_bus_active scenarios.

`timescale 1ns / 1ps

module tb_REQ_DATA_MEMORY_WRITE;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // DUT signals
    logic                clk_i;
    logic                rst_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;

    wire                 wb_clk_o;
    wire                 wb_rst_o;
    wire  [ISIZ-1:0]     iwb_adr_o;
    wire  [15:0]         iwb_dat_o;
    wire                 iwb_stb_o;
    wire                 iwb_we_o;
    wire  [1:0]          iwb_sel_o;
    wire  [DSIZ-1:0]     dwb_adr_o;
    wire  [7:0]          dwb_dat_o;
    wire                 dwb_stb_o;
    wire                 dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) u_dut (
        .clk_i     (clk_i),
        .rst_i     (rst_i),
        .int_i     (int_i),
        .inte_i    (inte_i),
        .iwb_dat_i (iwb_dat_i),
        .iwb_ack_i (iwb_ack_i),
        .dwb_dat_i (dwb_dat_i),
        .dwb_ack_i (dwb_ack_i),
        .wb_clk_o  (wb_clk_o),
        .wb_rst_o  (wb_rst_o),
        .iwb_adr_o (iwb_adr_o),
        .iwb_dat_o (iwb_dat_o),
        .iwb_stb_o (iwb_stb_o),
        .iwb_we_o  (iwb_we_o),
        .iwb_sel_o (iwb_sel_o),
        .dwb_adr_o (dwb_adr_o),
        .dwb_dat_o (dwb_dat_o),
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o)
    );

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model
    logic [15:0] i_mem [0:1023];

    // Data memory model
    logic [7:0]  d_mem [0:4095];

    // Test control
    integer      i;
    integer      instr_addr;

    // -----------------------------------------------------------------------
    // Tasks
    // -----------------------------------------------------------------------

    // Apply reset
    task automatic apply_reset();
        rst_i   <= 1'b1;
        int_i   <= 2'b00;
        inte_i  <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        repeat(5) @(posedge clk_i);
        rst_i   <= 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Initialize memories
    task automatic init_memories();
        for (i = 0; i < 1024; i++) begin
            i_mem[i] = 16'h0000;
        end
        for (i = 0; i < 4096; i++) begin
            d_mem[i] = 8'h00;
        end
    endtask

    // Load instruction into instruction memory
    task automatic load_instr(input [15:0] addr, input [15:0] instr);
        i_mem[addr[11:1]] = instr;
    endtask

    // Instruction memory response task
    task automatic iwb_respond();
        iwb_ack_i <= 1'b0;
        @(posedge clk_i);
        if (iwb_stb_o) begin
            @(posedge clk_i);
            iwb_dat_i <= i_mem[iwb_adr_o[11:1]];
            iwb_ack_i <= 1'b1;
            @(posedge clk_i);
            iwb_ack_i <= 1'b0;
        end
    endtask

    // Data memory response task
    task automatic dwb_respond();
        dwb_ack_i <= 1'b0;
        @(posedge clk_i);
        if (dwb_stb_o) begin
            @(posedge clk_i);
            if (dwb_we_o) begin
                d_mem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                dwb_dat_i <= d_mem[dwb_adr_o];
            end
            dwb_ack_i <= 1'b1;
            @(posedge clk_i);
            dwb_ack_i <= 1'b0;
        end
    endtask

    // Run cycles with memory responses
    task automatic run_cycles(input int n);
        for (int c = 0; c < n; c++) begin
            fork
                iwb_respond();
                dwb_respond();
            join
        end
    endtask

    // Check data memory against expected values
    task automatic check_d_mem(input [DSIZ-1:0] addr, input [7:0] expected, input string desc);
        if (d_mem[addr] !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] %s: addr=0x%0h, got=0x%0h, expected=0x%0h",
                   desc, addr, d_mem[addr], expected);
        end
    endtask

    // Check dwb bus signals during a write
    task automatic check_dwb_write_signals(input [DSIZ-1:0] exp_addr, input [7:0] exp_data, input string desc);
        while (!(dwb_stb_o && dwb_we_o)) begin
            @(posedge clk_i);
        end
        if (dwb_adr_o !== exp_addr) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] %s: address mismatch, got=0x%0h, expected=0x%0h",
                   desc, dwb_adr_o, exp_addr);
        end
        if (dwb_dat_o !== exp_data) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] %s: data mismatch, got=0x%0h, expected=0x%0h",
                   desc, dwb_dat_o, exp_data);
        end
        while (!dwb_ack_i) begin
            @(posedge clk_i);
        end
    endtask

    // Set BSR to a specific value (writes to aBSR at 0xFFE0)
    task automatic set_bsr(input [3:0] bsr_val);
        logic [7:0] bsr_data;
        bsr_data = {4'h0, bsr_val};
        // MOVLW bsr_val
        load_instr(instr_addr, {8'h0E, bsr_data});
        instr_addr = instr_addr + 16'h1;
        // MOVWF aBSR (0xFFE0) - file address 0xE0
        load_instr(instr_addr, 16'h6EE0);
        instr_addr = instr_addr + 16'h1;
    endtask

    // Write a value to a file register using MOVLW + MOVWF sequence
    task automatic write_file_reg(input [7:0] value, input [7:0] file_addr, input [3:0] bsr_val);
        // MOVLW value
        load_instr(instr_addr, {8'h0E, value});
        instr_addr = instr_addr + 16'h1;
        // Set BSR if needed
        set_bsr(bsr_val);
        // MOVWF file_addr
        load_instr(instr_addr, {8'h6E, file_addr});
        instr_addr = instr_addr + 16'h1;
    endtask

    // -----------------------------------------------------------------------
    // Main test sequence
    // -----------------------------------------------------------------------
    initial begin
        clk_i = 1'b0;
        rst_i = 1'b1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        iwb_dat_i = 16'h0000;
        dwb_dat_i = 8'h00;
        instr_addr = 16'h0000;

        init_memories();
        apply_reset();

        $display("=== REQ_DATA_MEMORY_WRITE Testbench ===");

        // ===================================================================
        // Test 1: write_to_wreg - Write to WREG (working register) via MOVWF
        // ===================================================================
        $display("Test 1: write_to_wreg");
        // WREG is memory-mapped at 0xFFE8 (aWREG).
        // To write to 0xFFE8, we need BSR=0xF and file address=0xE8.
        // MOVLW 0x55 -> WREG = 0x55
        // MOVWF 0xE8 (with BSR=0xF) -> writes WREG to 0xFFE8
        write_file_reg(8'h55, 8'hE8, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFE8, 8'h55, "write_to_wreg: WREG value at 0xFFE8");

        // ===================================================================
        // Test 2: write_to_file - Write to a file register (data memory)
        // ===================================================================
        $display("Test 2: write_to_file");
        // Write 0xAA to file register 0x020 (BSR=0x0, file_addr=0x20)
        write_file_reg(8'hAA, 8'h20, 4'h0);
        run_cycles(30);
        check_d_mem(12'h020, 8'hAA, "write_to_file: file register 0x020");

        // ===================================================================
        // Test 3: write_to_ext - Write to external data memory (non-SFR)
        // ===================================================================
        $display("Test 3: write_to_ext");
        // Write 0x3C to address 0x100 (BSR=0x1, file_addr=0x00)
        write_file_reg(8'h3C, 8'h00, 4'h1);
        run_cycles(30);
        check_d_mem(12'h100, 8'h3C, "write_to_ext: external memory 0x100");

        // ===================================================================
        // Test 4: data_bus_active - Verify data bus signals during write
        // ===================================================================
        $display("Test 4: data_bus_active");
        // Write 0xC3 to address 0x030 (BSR=0x0, file_addr=0x30)
        // MOVLW 0xC3
        load_instr(instr_addr, 16'h0EC3);
        instr_addr = instr_addr + 16'h1;
        // MOVWF 0x30
        load_instr(instr_addr, 16'h6E30);
        instr_addr = instr_addr + 16'h1;

        fork
            begin
                check_dwb_write_signals(12'h030, 8'hC3, "data_bus_active: write to 0x30");
            end
            begin
                run_cycles(30);
            end
        join

        // ===================================================================
        // Test 5: Multiple writes to different locations
        // ===================================================================
        $display("Test 5: Multiple writes");
        write_file_reg(8'h11, 8'h40, 4'h0);
        write_file_reg(8'h22, 8'h41, 4'h0);
        write_file_reg(8'h33, 8'h42, 4'h0);
        run_cycles(50);
        check_d_mem(12'h040, 8'h11, "Multiple writes: 0x40");
        check_d_mem(12'h041, 8'h22, "Multiple writes: 0x41");
        check_d_mem(12'h042, 8'h33, "Multiple writes: 0x42");

        // ===================================================================
        // Test 6: Write to SFR - STATUS register (0xFFD8)
        // ===================================================================
        $display("Test 6: Write to SFR - STATUS");
        // STATUS at 0xFFD8: BSR=0xF, file_addr=0xD8
        write_file_reg(8'h1F, 8'hD8, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFD8, 8'h1F, "Write to SFR: STATUS register");

        // ===================================================================
        // Test 7: Write to BSR register (0xFFE0)
        // ===================================================================
        $display("Test 7: Write to BSR");
        // BSR at 0xFFE0: BSR=0xF, file_addr=0xE0
        write_file_reg(8'h0F, 8'hE0, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFE0, 8'h0F, "Write to SFR: BSR register");

        // ===================================================================
        // Test 8: Write to FSR0L register (0xFFE9)
        // ===================================================================
        $display("Test 8: Write to FSR0L");
        write_file_reg(8'hAB, 8'hE9, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFE9, 8'hAB, "Write to SFR: FSR0L register");

        // ===================================================================
        // Test 9: Verify strobe and write enable timing
        // ===================================================================
        $display("Test 9: Strobe and write enable timing");
        // Write 0x5A to address 0x060 (BSR=0x0, file_addr=0x60)
        load_instr(instr_addr, 16'h0E5A);
        instr_addr = instr_addr + 16'h1;
        load_instr(instr_addr, 16'h6E60);
        instr_addr = instr_addr + 16'h1;

        fork
            begin
                while (!(dwb_stb_o && dwb_we_o)) begin
                    @(posedge clk_i);
                end
                if (dwb_stb_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Strobe not asserted during write");
                end
                if (dwb_we_o !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Write enable not asserted during write");
                end
                if (dwb_adr_o !== 12'h060) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Address mismatch during strobe check");
                end
                if (dwb_dat_o !== 8'h5A) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data mismatch during strobe check");
                end
                while (!dwb_ack_i) begin
                    @(posedge clk_i);
                end
                @(posedge clk_i);
                if (dwb_stb_o !== 1'b0) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Strobe not deasserted after ack");
                end
            end
            begin
                run_cycles(30);
            end
        join

        // ===================================================================
        // Test 10: Back-to-back writes
        // ===================================================================
        $display("Test 10: Back-to-back writes");
        write_file_reg(8'h01, 8'h70, 4'h0);
        write_file_reg(8'h02, 8'h71, 4'h0);
        run_cycles(40);
        check_d_mem(12'h070, 8'h01, "Back-to-back: 0x70");
        check_d_mem(12'h071, 8'h02, "Back-to-back: 0x71");

        // ===================================================================
        // Test 11: Write all zeros
        // ===================================================================
        $display("Test 11: Write all zeros");
        write_file_reg(8'h00, 8'h80, 4'h0);
        run_cycles(30);
        check_d_mem(12'h080, 8'h00, "Write zeros: 0x80");

        // ===================================================================
        // Test 12: Write all ones
        // ===================================================================
        $display("Test 12: Write all ones");
        write_file_reg(8'hFF, 8'h81, 4'h0);
        run_cycles(30);
        check_d_mem(12'h081, 8'hFF, "Write ones: 0x81");

        // ===================================================================
        // Test 13: Write to PRODL register (0xFFF3)
        // ===================================================================
        $display("Test 13: Write to PRODL");
        write_file_reg(8'h77, 8'hF3, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFF3, 8'h77, "Write to SFR: PRODL register");

        // ===================================================================
        // Test 14: Write to PRODH register (0xFFF4)
        // ===================================================================
        $display("Test 14: Write to PRODH");
        write_file_reg(8'h88, 8'hF4, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFF4, 8'h88, "Write to SFR: PRODH register");

        // ===================================================================
        // Test 15: Write to TBLPTRL register (0xFFF6)
        // ===================================================================
        $display("Test 15: Write to TBLPTRL");
        write_file_reg(8'h99, 8'hF6, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFF6, 8'h99, "Write to SFR: TBLPTRL register");

        // ===================================================================
        // Test 16: Write to TABLAT register (0xFFF5)
        // ===================================================================
        $display("Test 16: Write to TABLAT");
        write_file_reg(8'hAA, 8'hF5, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFF5, 8'hAA, "Write to SFR: TABLAT register");

        // ===================================================================
        // Test 17: Write to FSR1L and FSR1H
        // ===================================================================
        $display("Test 17: Write to FSR1L and FSR1H");
        write_file_reg(8'h12, 8'hE1, 4'hF);
        write_file_reg(8'h34, 8'hE2, 4'hF);
        run_cycles(40);
        check_d_mem(12'hFE1, 8'h12, "Write to SFR: FSR1L");
        check_d_mem(12'hFE2, 8'h34, "Write to SFR: FSR1H");

        // ===================================================================
        // Test 18: Write to FSR2L and FSR2H
        // ===================================================================
        $display("Test 18: Write to FSR2L and FSR2H");
        write_file_reg(8'h56, 8'hD9, 4'hF);
        write_file_reg(8'h78, 8'hDA, 4'hF);
        run_cycles(40);
        check_d_mem(12'hFD9, 8'h56, "Write to SFR: FSR2L");
        check_d_mem(12'hFDA, 8'h78, "Write to SFR: FSR2H");

        // ===================================================================
        // Test 19: Write to WDTCON register (0xFFD1)
        // ===================================================================
        $display("Test 19: Write to WDTCON");
        write_file_reg(8'h9A, 8'hD1, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFD1, 8'h9A, "Write to SFR: WDTCON");

        // ===================================================================
        // Test 20: Write to PRNG register (0xFFD4)
        // ===================================================================
        $display("Test 20: Write to PRNG");
        write_file_reg(8'hBC, 8'hD4, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFD4, 8'hBC, "Write to SFR: PRNG");

        // ===================================================================
        // Test 21: Write to PCL register (0xFFF9)
        // ===================================================================
        $display("Test 21: Write to PCL");
        write_file_reg(8'hDE, 8'hF9, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFF9, 8'hDE, "Write to SFR: PCL");

        // ===================================================================
        // Test 22: Write to PCLATH register (0xFFFA)
        // ===================================================================
        $display("Test 22: Write to PCLATH");
        write_file_reg(8'hED, 8'hFA, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFFA, 8'hED, "Write to SFR: PCLATH");

        // ===================================================================
        // Test 23: Write to PCLATU register (0xFFFB)
        // ===================================================================
        $display("Test 23: Write to PCLATU");
        write_file_reg(8'hBE, 8'hFB, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFFB, 8'hBE, "Write to SFR: PCLATU");

        // ===================================================================
        // Test 24: Write to STKPTR register (0xFFFC)
        // ===================================================================
        $display("Test 24: Write to STKPTR");
        write_file_reg(8'hEF, 8'hFC, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFFC, 8'hEF, "Write to SFR: STKPTR");

        // ===================================================================
        // Test 25: Write to TOSL register (0xFFFD)
        // ===================================================================
        $display("Test 25: Write to TOSL");
        write_file_reg(8'h13, 8'hFD, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFFD, 8'h13, "Write to SFR: TOSL");

        // ===================================================================
        // Test 26: Write to TOSH register (0xFFFE)
        // ===================================================================
        $display("Test 26: Write to TOSH");
        write_file_reg(8'h24, 8'hFE, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFFE, 8'h24, "Write to SFR: TOSH");

        // ===================================================================
        // Test 27: Write to TOSU register (0xFFFF)
        // ===================================================================
        $display("Test 27: Write to TOSU");
        write_file_reg(8'h35, 8'hFF, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFFF, 8'h35, "Write to SFR: TOSU");

        // ===================================================================
        // Test 28: Write via indirect addressing (INDF0)
        // ===================================================================
        $display("Test 28: Write via indirect addressing (INDF0)");
        // Set FSR0 to point to 0x050 (FSR0H=0x0, FSR0L=0x50)
        write_file_reg(8'h50, 8'hE9, 4'hF); // FSR0L = 0x50
        write_file_reg(8'h00, 8'hEA, 4'hF); // FSR0H = 0x00
        // Write 0x46 to INDF0 (0xFFEF, file_addr=0xEF, BSR=0xF)
        write_file_reg(8'h46, 8'hEF, 4'hF);
        run_cycles(50);
        check_d_mem(12'h050, 8'h46, "Write via INDF0: target address 0x50");

        // ===================================================================
        // Test 29: Write via POSTINC0
        // ===================================================================
        $display("Test 29: Write via POSTINC0");
        // Set FSR0 to 0x060
        write_file_reg(8'h60, 8'hE9, 4'hF); // FSR0L = 0x60
        write_file_reg(8'h00, 8'hEA, 4'hF); // FSR0H = 0x00
        // Write 0x57 to POSTINC0 (0xFFEE, file_addr=0xEE, BSR=0xF)
        write_file_reg(8'h57, 8'hEE, 4'hF);
        run_cycles(50);
        check_d_mem(12'h060, 8'h57, "Write via POSTINC0: target address 0x60");
        check_d_mem(12'hFE9, 8'h61, "Write via POSTINC0: FSR0L incremented to 0x61");

        // ===================================================================
        // Test 30: Write via POSTDEC0
        // ===================================================================
        $display("Test 30: Write via POSTDEC0");
        // Set FSR0 to 0x070
        write_file_reg(8'h70, 8'hE9, 4'hF); // FSR0L = 0x70
        write_file_reg(8'h00, 8'hEA, 4'hF); // FSR0H = 0x00
        // Write 0x68 to POSTDEC0 (0xFFED, file_addr=0xED, BSR=0xF)
        write_file_reg(8'h68, 8'hED, 4'hF);
        run_cycles(50);
        check_d_mem(12'h070, 8'h68, "Write via POSTDEC0: target address 0x70");
        check_d_mem(12'hFE9, 8'h6F, "Write via POSTDEC0: FSR0L decremented to 0x6F");

        // ===================================================================
        // Test 31: Write via PREINC0
        // ===================================================================
        $display("Test 31: Write via PREINC0");
        // Set FSR0 to 0x080
        write_file_reg(8'h80, 8'hE9, 4'hF); // FSR0L = 0x80
        write_file_reg(8'h00, 8'hEA, 4'hF); // FSR0H = 0x00
        // Write 0x79 to PREINC0 (0xFFEC, file_addr=0xEC, BSR=0xF)
        write_file_reg(8'h79, 8'hEC, 4'hF);
        run_cycles(50);
        check_d_mem(12'h081, 8'h79, "Write via PREINC0: target address 0x81");
        check_d_mem(12'hFE9, 8'h81, "Write via PREINC0: FSR0L pre-incremented to 0x81");

        // ===================================================================
        // Test 32: Write to address boundary 0x000
        // ===================================================================
        $display("Test 32: Write to address boundary 0x000");
        write_file_reg(8'hA5, 8'h00, 4'h0);
        run_cycles(30);
        check_d_mem(12'h000, 8'hA5, "Write to address 0x000");

        // ===================================================================
        // Test 33: Write to address boundary 0xFFF
        // ===================================================================
        $display("Test 33: Write to address boundary 0xFFF");
        // 0xFFF requires BSR=0xF, file_addr=0xFF
        write_file_reg(8'h5A, 8'hFF, 4'hF);
        run_cycles(30);
        check_d_mem(12'hFFF, 8'h5A, "Write to address 0xFFF");

        // ===================================================================
        // All tests passed
        // ===================================================================
        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        $finish;
    end

endmodule
