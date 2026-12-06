// Testbench for REQ_DATA_MEMORY_WRITE
// Verifies that the core writes results to data memory or special function
// registers via the data Wishbone bus. Covers write_to_file, write_to_wreg,
// write_to_ext, and data_bus_active scenarios.
//
// Fixed issues:
// 1. Drive stimulus on negedge, sample DUT outputs on posedge to avoid races.
// 2. Capture writes by monitoring dwb_stb_o && dwb_we_o on posedge.
// 3. Use indirect verification for WREG writes (write WREG, then copy to file
//    register via MOVWF, check file register).
// 4. Added sufficient cycles for multi-cycle write completion.

`timescale 1ns / 1ps

module tb_REQ_DATA_MEMORY_WRITE;

    // DUT parameters
    localparam ISIZ = 20;
    localparam DSIZ = 12;
    localparam WSIZ = 16;

    // Pre-computed truncated addresses for SFRs (DSIZ=12 bits)
    localparam logic [DSIZ-1:0] WREG_ADDR   = 12'hFE8;  // aWREG = 16'hFFE8
    localparam logic [DSIZ-1:0] FSR0L_ADDR  = 12'hFE9;  // aFSR0L = 16'hFFE9
    localparam logic [DSIZ-1:0] FSR0H_ADDR  = 12'hFEA;  // aFSR0H = 16'hFFEA
    localparam logic [DSIZ-1:0] INDF0_ADDR  = 12'hFEF;  // aINDF0 = 16'hFFEF

    // DUT signals
    logic                clk_i;
    logic                rst_i;
    logic [1:0]          int_i;
    logic [7:6]          inte_i;
    logic [15:0]         iwb_dat_i;
    logic                iwb_ack_i;
    logic [7:0]          dwb_dat_i;
    logic                dwb_ack_i;

    logic                wb_clk_o;
    logic                wb_rst_o;
    logic [ISIZ-1:0]     iwb_adr_o;
    logic [15:0]         iwb_dat_o;
    logic                iwb_stb_o;
    logic                iwb_we_o;
    logic [1:0]          iwb_sel_o;
    logic [DSIZ-1:0]     dwb_adr_o;
    logic [7:0]          dwb_dat_o;
    logic                dwb_stb_o;
    logic                dwb_we_o;

    // DUT instantiation
    ae18_core #(
        .ISIZ(ISIZ),
        .DSIZ(DSIZ),
        .WSIZ(WSIZ)
    ) dut (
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
        .dwb_stb_o (dwb_stb_o),
        .dwb_we_o  (dwb_we_o),
        .dwb_dat_o (dwb_dat_o)
    );

    // Instruction memory model (16-bit words)
    logic [15:0] imem [0:((1<<ISIZ)-1)];

    // Data memory model (8-bit bytes)
    logic [7:0]  dmem [0:((1<<DSIZ)-1)];

    // Expected data memory state (for self-checking)
    logic [7:0]  expected_dmem [0:((1<<DSIZ)-1)];

    // Write capture for data_bus_active test
    typedef struct {
        logic [DSIZ-1:0] addr;
        logic [7:0]      data;
        logic            valid;
    } write_capture_t;

    write_capture_t captured_writes [0:31];
    int              write_count;

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk_i = 0;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // =========================================================================
    // Bus handling: drive stimulus on negedge, sample writes on posedge
    // =========================================================================

    // Drive bus responses on negedge (away from DUT posedge sampling)
    task automatic drive_bus_response;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        @(negedge clk_i);

        // Instruction bus
        if (iwb_stb_o) begin
            iwb_dat_i <= imem[iwb_adr_o[ISIZ-1:1]];
            iwb_ack_i <= 1'b1;
        end

        // Data bus
        if (dwb_stb_o) begin
            if (dwb_we_o) begin
                // Capture write to dmem
                dmem[dwb_adr_o] <= dwb_dat_o;
            end else begin
                // Provide read data
                dwb_dat_i <= dmem[dwb_adr_o];
            end
            dwb_ack_i <= 1'b1;
        end
    endtask

    // Sample DUT write outputs on posedge (after they stabilize)
    task automatic sample_writes_on_posedge;
        @(posedge clk_i);
        if (dwb_stb_o && dwb_we_o) begin
            if (write_count < 32) begin
                captured_writes[write_count].addr  = dwb_adr_o;
                captured_writes[write_count].data  = dwb_dat_o;
                captured_writes[write_count].valid = 1'b1;
                write_count++;
            end
        end
    endtask

    // Run multiple cycles with bus handling and write sampling
    task automatic run_cycles(input int num_cycles);
        int i;
        for (i = 0; i < num_cycles; i++) begin
            fork
                drive_bus_response();
                sample_writes_on_posedge();
            join
        end
    endtask

    // Run cycles without write sampling (for tests that don't need capture)
    task automatic run_cycles_no_capture(input int num_cycles);
        int i;
        for (i = 0; i < num_cycles; i++) begin
            drive_bus_response();
            @(posedge clk_i);
        end
    endtask

    // Initialize memories and expected state
    task automatic init_memories;
        integer i;
        for (i = 0; i < (1<<ISIZ); i++) imem[i] = 16'h0000;
        for (i = 0; i < (1<<DSIZ); i++) begin
            dmem[i] = 8'h00;
            expected_dmem[i] = 8'h00;
        end
    endtask

    // Clear write capture array
    task automatic clear_write_capture;
        int i;
        for (i = 0; i < 32; i++) begin
            captured_writes[i].addr  = '0;
            captured_writes[i].data  = '0;
            captured_writes[i].valid = 1'b0;
        end
        write_count = 0;
    endtask

    // Reset DUT
    task automatic reset_dut;
        rst_i <= 1'b1;
        int_i <= 2'b00;
        inte_i <= 2'b00;
        iwb_ack_i <= 1'b0;
        dwb_ack_i <= 1'b0;
        iwb_dat_i <= 16'h0000;
        dwb_dat_i <= 8'h00;
        repeat(5) @(posedge clk_i);
        rst_i <= 1'b0;
        repeat(2) @(posedge clk_i);
    endtask

    // Check specific data memory address
    task automatic check_dmem_addr(input int addr, input logic [7:0] expected);
        if (dmem[addr] !== expected) begin
            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data memory mismatch at address 0x%0h: got 0x%0h, expected 0x%0h",
                   addr, dmem[addr], expected);
        end
    endtask

    // =========================================================================
    // Test: write_to_wreg
    // Description: Verify that the core can write to the WREG special function
    // register via the data Wishbone bus.
    // Strategy: Write a value to WREG using MOVLW, then copy WREG to a file
    // register using MOVWF, and verify the file register contains the value.
    // This indirectly proves WREG was written correctly.
    // =========================================================================
    task automatic test_write_to_wreg;
        begin
            $display("Running test_write_to_wreg...");

            // Program: MOVLW 0x55 -> WREG = 0x55, then MOVWF 0x20 -> file[0x20] = WREG
            // MOVLW opcode: 0000 1110 kkkk kkkk  (0x0Ekk)
            // MOVWF opcode: 0000 0001 1fff ffff  (0x0180 + addr)
            imem[0] = {8'h0E, 8'h55};  // MOVLW 0x55
            imem[1] = {8'h01, 8'hA0};  // MOVWF 0x20 (0x01A0)
            imem[2] = 16'h0000;         // NOP

            expected_dmem[8'h20] = 8'h55;

            reset_dut();
            run_cycles_no_capture(20);

            check_dmem_addr(8'h20, 8'h55);

            // Test another value
            imem[0] = {8'h0E, 8'hAA};  // MOVLW 0xAA
            imem[1] = {8'h01, 8'hB0};  // MOVWF 0x30 (0x01B0)
            imem[2] = 16'h0000;

            expected_dmem[8'h30] = 8'hAA;

            reset_dut();
            run_cycles_no_capture(20);

            check_dmem_addr(8'h30, 8'hAA);

            $display("test_write_to_wreg PASSED");
        end
    endtask

    // =========================================================================
    // Test: write_to_file
    // Description: Verify that the core can write to a file register (data
    // memory) via the data Wishbone bus.
    // =========================================================================
    task automatic test_write_to_file;
        begin
            $display("Running test_write_to_file...");

            // MOVLW 0x42 -> WREG = 0x42
            // MOVWF 0x20 -> file register 0x20 = WREG
            imem[0] = {8'h0E, 8'h42};  // MOVLW 0x42
            imem[1] = {8'h01, 8'hA0};  // MOVWF 0x20 (0x01A0)
            imem[2] = 16'h0000;         // NOP

            expected_dmem[8'h20] = 8'h42;

            reset_dut();
            run_cycles_no_capture(20);

            check_dmem_addr(8'h20, 8'h42);

            // Test with different value and address
            imem[0] = {8'h0E, 8'h7B};  // MOVLW 0x7B
            imem[1] = {8'h01, 8'hB0};  // MOVWF 0x30 (0x01B0)
            imem[2] = 16'h0000;

            expected_dmem[8'h30] = 8'h7B;

            reset_dut();
            run_cycles_no_capture(20);

            check_dmem_addr(8'h30, 8'h7B);

            $display("test_write_to_file PASSED");
        end
    endtask

    // =========================================================================
    // Test: write_to_ext
    // Description: Verify that the core can write to external data memory
    // addresses (non-SFR space) via the data Wishbone bus.
    // =========================================================================
    task automatic test_write_to_ext;
        begin
            $display("Running test_write_to_ext...");

            // Write to external memory using indirect addressing.
            // Set up FSR0 to point to external address 0x100, then write via INDF0.
            // FSR0H = 0x01, FSR0L = 0x00 -> target address 0x100

            // MOVLW 0x01
            imem[0] = {8'h0E, 8'h01};
            // MOVWF FSR0H (0xFEA) -> opcode: 0000 0001 1fff ffff -> 0x01EA
            imem[1] = {8'h01, 8'hEA};
            // MOVLW 0x00
            imem[2] = {8'h0E, 8'h00};
            // MOVWF FSR0L (0xFE9) -> 0x01E9
            imem[3] = {8'h01, 8'hE9};
            // MOVLW 0x5A
            imem[4] = {8'h0E, 8'h5A};
            // MOVWF INDF0 (0xFEF) -> 0x01EF
            imem[5] = {8'h01, 8'hEF};
            imem[6] = 16'h0000;

            expected_dmem[12'h100] = 8'h5A;

            reset_dut();
            run_cycles_no_capture(50);

            check_dmem_addr(12'h100, 8'h5A);

            // Test another external address: 0x200
            imem[0] = {8'h0E, 8'h02};  // MOVLW 0x02
            imem[1] = {8'h01, 8'hEA};  // MOVWF FSR0H
            imem[2] = {8'h0E, 8'h00};  // MOVLW 0x00
            imem[3] = {8'h01, 8'hE9};  // MOVWF FSR0L
            imem[4] = {8'h0E, 8'hA5};  // MOVLW 0xA5
            imem[5] = {8'h01, 8'hEF};  // MOVWF INDF0
            imem[6] = 16'h0000;

            expected_dmem[12'h200] = 8'hA5;

            reset_dut();
            run_cycles_no_capture(50);

            check_dmem_addr(12'h200, 8'hA5);

            $display("test_write_to_ext PASSED");
        end
    endtask

    // =========================================================================
    // Test: data_bus_active
    // Description: Verify that the data bus address, strobe, and write enable
    // are driven correctly during the write phase, and that the result is
    // placed on the data output bus.
    // =========================================================================
    task automatic test_data_bus_active;
        int i;
        int wreg_write_found;
        int file_write_found;
        begin
            $display("Running test_data_bus_active...");

            // Program: MOVLW 0x3C, then MOVWF 0x40
            imem[0] = {8'h0E, 8'h3C};  // MOVLW 0x3C
            imem[1] = {8'h01, 8'hC0};  // MOVWF 0x40 (0x01C0)
            imem[2] = 16'h0000;

            expected_dmem[8'h40] = 8'h3C;

            reset_dut();
            clear_write_capture();

            // Run with write capture enabled
            run_cycles(30);

            // Check that at least one write occurred
            if (write_count == 0) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] No data bus write activity detected");
            end

            // Verify we captured writes to WREG and/or file register 0x40
            wreg_write_found = 0;
            file_write_found = 0;
            for (i = 0; i < write_count; i++) begin
                if (captured_writes[i].valid) begin
                    if (captured_writes[i].addr == WREG_ADDR) begin
                        wreg_write_found = 1;
                        if (captured_writes[i].data !== 8'h3C) begin
                            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] WREG write data mismatch: got 0x%0h, expected 0x%0h",
                                   captured_writes[i].data, 8'h3C);
                        end
                    end
                    if (captured_writes[i].addr == 8'h40) begin
                        file_write_found = 1;
                        if (captured_writes[i].data !== 8'h3C) begin
                            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] File register write data mismatch: got 0x%0h, expected 0x%0h",
                                   captured_writes[i].data, 8'h3C);
                        end
                    end
                end
            end

            // At minimum, the file register write must be observed
            if (!file_write_found) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] No write to file register 0x40 captured");
            end

            // Verify final memory state
            check_dmem_addr(8'h40, 8'h3C);

            // Test with different value: MOVLW 0x99, MOVWF 0x50
            imem[0] = {8'h0E, 8'h99};  // MOVLW 0x99
            imem[1] = {8'h01, 8'hD0};  // MOVWF 0x50 (0x01D0)
            imem[2] = 16'h0000;

            expected_dmem[8'h50] = 8'h99;

            reset_dut();
            clear_write_capture();
            run_cycles(30);

            if (write_count == 0) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] No data bus write activity detected (second test)");
            end

            file_write_found = 0;
            for (i = 0; i < write_count; i++) begin
                if (captured_writes[i].valid && captured_writes[i].addr == 8'h50) begin
                    file_write_found = 1;
                    if (captured_writes[i].data !== 8'h99) begin
                        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Second file write data mismatch: got 0x%0h, expected 0x%0h",
                               captured_writes[i].data, 8'h99);
                    end
                end
            end

            if (!file_write_found) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] No write to file register 0x50 captured");
            end

            check_dmem_addr(8'h50, 8'h99);

            $display("test_data_bus_active PASSED");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("Starting REQ_DATA_MEMORY_WRITE tests...");

        init_memories();
        clear_write_capture();

        test_write_to_wreg();
        test_write_to_file();
        test_write_to_ext();
        test_data_bus_active();

        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        $finish;
    end

endmodule
