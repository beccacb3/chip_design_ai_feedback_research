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

    // Clock generation
    localparam CLK_PERIOD = 10;
    initial clk_i = 0;
    always #(CLK_PERIOD/2) clk_i = ~clk_i;

    // =========================================================================
    // Bus handling tasks
    // All stimulus is driven on negedge to avoid races with DUT posedge sampling
    // =========================================================================

    // Handle both instruction and data bus for one cycle
    task automatic handle_buses;
        // Drive defaults before negedge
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

    // Run multiple cycles with bus handling
    task automatic run_cycles(input int num_cycles);
        int i;
        for (i = 0; i < num_cycles; i++) begin
            handle_buses();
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
    // =========================================================================
    task automatic test_write_to_wreg;
        begin
            $display("Running test_write_to_wreg...");

            // Program: MOVLW 0x55 -> WREG = 0x55
            // MOVLW opcode: 0000 1110 kkkk kkkk  (0x0Ekk)
            imem[0] = {8'h0E, 8'h55};  // MOVLW 0x55
            imem[1] = 16'h0000;         // NOP (effectively)

            // Expected: WREG should contain 0x55 after execution
            expected_dmem[WREG_ADDR] = 8'h55;

            reset_dut();
            run_cycles(10);

            check_dmem_addr(WREG_ADDR, 8'h55);

            // Test another value
            imem[0] = {8'h0E, 8'hAA};  // MOVLW 0xAA
            expected_dmem[WREG_ADDR] = 8'hAA;

            reset_dut();
            run_cycles(10);

            check_dmem_addr(WREG_ADDR, 8'hAA);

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
            // MOVLW opcode: 0000 1110 kkkk kkkk (0x0Ekk)
            // MOVWF opcode: 0000 0001 1fff ffff (0x0180 + addr)
            // For address 0x20: 0x0180 | 0x20 = 0x01A0

            imem[0] = {8'h0E, 8'h42};  // MOVLW 0x42
            imem[1] = {8'h01, 8'hA0};  // MOVWF 0x20 (0x01A0)
            imem[2] = 16'h0000;         // NOP

            expected_dmem[WREG_ADDR] = 8'h42;  // WREG
            expected_dmem[8'h20]     = 8'h42;  // file register

            reset_dut();
            run_cycles(20);

            check_dmem_addr(8'h20, 8'h42);
            check_dmem_addr(WREG_ADDR, 8'h42);

            // Test with different value and address
            imem[0] = {8'h0E, 8'h7B};  // MOVLW 0x7B
            imem[1] = {8'h01, 8'hB0};  // MOVWF 0x30 (0x01B0)
            imem[2] = 16'h0000;

            expected_dmem[WREG_ADDR] = 8'h7B;
            expected_dmem[8'h30]     = 8'h7B;

            reset_dut();
            run_cycles(20);

            check_dmem_addr(8'h30, 8'h7B);
            check_dmem_addr(WREG_ADDR, 8'h7B);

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
            run_cycles(40);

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
            run_cycles(40);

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
        logic [DSIZ-1:0] captured_addr;
        logic [7:0]      captured_data;
        logic            captured_stb;
        logic            captured_we;
        int              write_count;
        int              cycle;
        begin
            $display("Running test_data_bus_active...");

            // Program a simple write to WREG
            imem[0] = {8'h0E, 8'h3C};  // MOVLW 0x3C
            imem[1] = 16'h0000;

            expected_dmem[WREG_ADDR] = 8'h3C;

            reset_dut();

            write_count = 0;
            captured_addr = '0;
            captured_data = '0;
            captured_stb = 1'b0;
            captured_we = 1'b0;

            // Monitor the data bus for write transactions over several cycles
            for (cycle = 0; cycle < 20; cycle++) begin
                @(negedge clk_i);
                if (dwb_stb_o && dwb_we_o) begin
                    captured_addr = dwb_adr_o;
                    captured_data = dwb_dat_o;
                    captured_stb = dwb_stb_o;
                    captured_we = dwb_we_o;
                    write_count++;
                end
                // Handle bus responses
                iwb_ack_i <= 1'b0;
                dwb_ack_i <= 1'b0;
                if (iwb_stb_o) begin
                    iwb_dat_i <= imem[iwb_adr_o[ISIZ-1:1]];
                    iwb_ack_i <= 1'b1;
                end
                if (dwb_stb_o) begin
                    if (dwb_we_o) begin
                        dmem[dwb_adr_o] <= dwb_dat_o;
                    end else begin
                        dwb_dat_i <= dmem[dwb_adr_o];
                    end
                    dwb_ack_i <= 1'b1;
                end
            end

            // Check that at least one write occurred
            if (write_count == 0) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] No data bus write activity detected");
            end

            // Check that the write was to WREG with correct data
            if (captured_addr !== WREG_ADDR) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Write address mismatch: got 0x%0h, expected 0x%0h",
                       captured_addr, WREG_ADDR);
            end

            if (captured_data !== 8'h3C) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Write data mismatch: got 0x%0h, expected 0x%0h",
                       captured_data, 8'h3C);
            end

            if (captured_stb !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Strobe not asserted during write");
            end

            if (captured_we !== 1'b1) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Write enable not asserted during write");
            end

            // Verify the data actually landed in memory
            check_dmem_addr(WREG_ADDR, 8'h3C);

            // Test with a file register write to check address and data
            imem[0] = {8'h0E, 8'h99};  // MOVLW 0x99
            imem[1] = {8'h01, 8'hC0};  // MOVWF 0x40 (0x01C0)
            imem[2] = 16'h0000;

            expected_dmem[8'h40] = 8'h99;

            reset_dut();

            write_count = 0;
            captured_addr = '0;
            captured_data = '0;
            captured_stb = 1'b0;
            captured_we = 1'b0;

            for (cycle = 0; cycle < 30; cycle++) begin
                @(negedge clk_i);
                if (dwb_stb_o && dwb_we_o) begin
                    captured_addr = dwb_adr_o;
                    captured_data = dwb_dat_o;
                    captured_stb = dwb_stb_o;
                    captured_we = dwb_we_o;
                    write_count++;
                end
                iwb_ack_i <= 1'b0;
                dwb_ack_i <= 1'b0;
                if (iwb_stb_o) begin
                    iwb_dat_i <= imem[iwb_adr_o[ISIZ-1:1]];
                    iwb_ack_i <= 1'b1;
                end
                if (dwb_stb_o) begin
                    if (dwb_we_o) begin
                        dmem[dwb_adr_o] <= dwb_dat_o;
                    end else begin
                        dwb_dat_i <= dmem[dwb_adr_o];
                    end
                    dwb_ack_i <= 1'b1;
                end
            end

            // We should have at least two writes (WREG and file register)
            if (write_count < 2) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Insufficient write activity: %0d writes", write_count);
            end

            // Check final memory state
            check_dmem_addr(8'h40, 8'h99);

            $display("test_data_bus_active PASSED");
        end
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================
    initial begin
        $display("Starting REQ_DATA_MEMORY_WRITE tests...");

        init_memories();

        test_write_to_wreg();
        test_write_to_file();
        test_write_to_ext();
        test_data_bus_active();

        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        $finish;
    end

endmodule
