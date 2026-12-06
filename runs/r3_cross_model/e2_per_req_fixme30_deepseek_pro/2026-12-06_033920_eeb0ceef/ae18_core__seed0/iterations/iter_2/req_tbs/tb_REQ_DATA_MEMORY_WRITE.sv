`timescale 1ns / 1ps

module tb_REQ_DATA_MEMORY_WRITE;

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

    // Other DUT outputs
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

    // Clock generation
    always #5 clk_i = ~clk_i;

    // Instruction memory model (word addressed, 16-bit words)
    logic [15:0] instr_mem [0:1023];

    // Data memory model (byte addressed, 8-bit bytes)
    logic [7:0]  data_mem [0:4095];

    // Expected write tracking using separate queues (no unpacked structs)
    logic [11:0] exp_addr_q [$];
    logic [7:0]  exp_data_q [$];
    integer      write_count;
    integer      test_active;  // Flag to suppress unexpected write errors during reset

    // Test control
    integer i;

    // Instruction opcodes
    localparam [15:0] MOVLW = 16'h0E00;
    localparam [15:0] MOVWF = 16'h6E00;
    localparam [15:0] NOP   = 16'h0000;

    // =========================================================================
    // Tasks
    // =========================================================================

    // Initialize all signals
    task automatic init_signals;
        clk_i = 0;
        rst_i = 1;
        int_i = 2'b00;
        inte_i = 2'b00;
        iwb_dat_i = 16'h0000;
        iwb_ack_i = 1'b0;
        dwb_dat_i = 8'h00;
        dwb_ack_i = 1'b0;
        write_count = 0;
        test_active = 0;
        exp_addr_q.delete();
        exp_data_q.delete();
    endtask

    // Reset the DUT
    task automatic do_reset;
        rst_i = 1;
        iwb_ack_i = 1'b0;
        dwb_ack_i = 1'b0;
        test_active = 0;
        repeat(10) @(posedge clk_i);
        rst_i = 0;
        repeat(5) @(posedge clk_i);
        test_active = 1;
    endtask

    // Load instruction into memory model
    task automatic load_instr(input integer addr, input [15:0] instr);
        instr_mem[addr] = instr;
    endtask

    // Load multiple instructions
    task automatic load_program(input integer start_addr, input [15:0] instrs []);
        integer j;
        for (j = 0; j < instrs.size(); j++) begin
            instr_mem[start_addr + j] = instrs[j];
        end
    endtask

    // Instruction memory response
    task automatic handle_iwb;
        logic [11:0] word_addr;
        forever begin
            @(posedge clk_i);
            if (iwb_stb_o && !iwb_ack_i) begin
                @(posedge clk_i);
                if (iwb_stb_o) begin
                    // Use lower 12 bits of address to index instruction memory
                    // (word addressed, so bits [11:1] for 1024 entries)
                    word_addr = iwb_adr_o[11:1];
                    iwb_dat_i <= instr_mem[word_addr];
                    iwb_ack_i <= 1'b1;
                    @(posedge clk_i);
                    iwb_ack_i <= 1'b0;
                end
            end
        end
    endtask

    // Data memory response
    task automatic handle_dwb;
        forever begin
            @(posedge clk_i);
            if (dwb_stb_o && !dwb_ack_i) begin
                @(posedge clk_i);
                if (dwb_stb_o) begin
                    if (dwb_we_o) begin
                        data_mem[dwb_adr_o] <= dwb_dat_o;
                    end else begin
                        dwb_dat_i <= data_mem[dwb_adr_o];
                    end
                    dwb_ack_i <= 1'b1;
                    @(posedge clk_i);
                    dwb_ack_i <= 1'b0;
                end
            end
        end
    endtask

    // Monitor data bus writes using Wishbone handshake protocol.
    // A write transaction begins when dwb_stb_o and dwb_we_o are both high.
    // The address and data are captured at that point.
    // The transaction completes when dwb_ack_i is subsequently asserted.
    task automatic monitor_dwb_write;
        logic [11:0] cap_addr;
        logic [7:0]  cap_data;
        logic        write_pending;
        logic [11:0] exp_addr;
        logic [7:0]  exp_data;

        write_pending = 1'b0;
        cap_addr = 12'h000;
        cap_data = 8'h00;

        forever begin
            @(posedge clk_i);

            // Capture write request when stb and we are both asserted
            if (dwb_stb_o && dwb_we_o && !write_pending) begin
                cap_addr = dwb_adr_o;
                cap_data = dwb_dat_o;
                write_pending = 1'b1;
            end

            // Transaction completes when ack is asserted
            if (write_pending && dwb_ack_i) begin
                // Only check if test is active (not during reset)
                if (test_active) begin
                    // Check against expected queue
                    if (exp_addr_q.size() > 0) begin
                        exp_addr = exp_addr_q.pop_front();
                        exp_data = exp_data_q.pop_front();
                        if (cap_addr !== exp_addr) begin
                            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Address mismatch. Expected: %h, Got: %h",
                                   exp_addr, cap_addr);
                        end
                        if (cap_data !== exp_data) begin
                            $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Data mismatch at addr=%h. Expected: %h, Got: %h",
                                   cap_addr, exp_data, cap_data);
                        end
                        write_count++;
                    end else begin
                        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Unexpected write detected at addr=%h data=%h",
                               cap_addr, cap_data);
                    end
                end
                write_pending = 1'b0;
            end

            // If stb drops before ack, the transaction is aborted
            if (write_pending && !dwb_stb_o && !dwb_ack_i) begin
                write_pending = 1'b0;
            end
        end
    endtask

    // Wait for a specific number of clock cycles
    task automatic wait_cycles(input integer n);
        repeat(n) @(posedge clk_i);
    endtask

    // Expect a write to data memory (add to queue)
    task automatic expect_write(input [11:0] addr, input [7:0] data);
        exp_addr_q.push_back(addr);
        exp_data_q.push_back(data);
    endtask

    // Wait until all expected writes are completed
    task automatic wait_for_writes(input integer expected_count, input integer timeout_cycles);
        integer start_cycle;
        start_cycle = 0;
        while (write_count < expected_count) begin
            @(posedge clk_i);
            start_cycle++;
            if (start_cycle > timeout_cycles) begin
                $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Timeout waiting for writes. Expected: %0d, Got: %0d",
                       expected_count, write_count);
            end
        end
    endtask

    // =========================================================================
    // Test scenarios
    // =========================================================================

    // Scenario: write_to_wreg - Write to WREG via MOVLW instruction
    task automatic test_write_to_wreg;
        $display("TEST: write_to_wreg - Writing to WREG via MOVLW");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program: MOVLW 0x55 (load 0x55 into WREG)
        // WREG is at address 0xFFE8, which maps to data memory address 0xFE8
        instr_mem[0] = {8'h0E, 8'h55};  // MOVLW 0x55
        instr_mem[1] = {8'hEF, 8'h00};  // GOTO 0 (infinite loop)

        do_reset();

        // Expect write to WREG (address 0xFE8 in 12-bit data space)
        expect_write(12'hFE8, 8'h55);

        // Wait for the write to complete
        wait_for_writes(1, 500);

        $display("PASS: write_to_wreg - WREG write verified");
    endtask

    // Scenario: write_to_file - Write to a file register via MOVWF
    task automatic test_write_to_file;
        $display("TEST: write_to_file - Writing to file register via MOVWF");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0xAA  -> WREG = 0xAA
        // MOVWF 0x20  -> File register 0x20 = WREG
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'hAA};  // MOVLW 0xAA
        instr_mem[1] = {8'h6E, 8'h20};  // MOVWF 0x20
        instr_mem[2] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect write to WREG (0xFE8) with 0xAA
        expect_write(12'hFE8, 8'hAA);
        // Expect write to file register 0x20
        expect_write(12'h020, 8'hAA);

        wait_for_writes(2, 500);

        $display("PASS: write_to_file - File register write verified");
    endtask

    // Scenario: write_to_ext - Write to extended memory via BSR
    task automatic test_write_to_ext;
        $display("TEST: write_to_ext - Writing to extended memory via BSR");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLB 0x01  -> BSR = 0x01 (bank 1)
        // MOVLW 0xCC  -> WREG = 0xCC
        // MOVWF 0x20  -> File register in bank 1 (address = 0x120)
        // GOTO loop
        instr_mem[0] = {8'h01, 8'h01};  // MOVLB 0x01
        instr_mem[1] = {8'h0E, 8'hCC};  // MOVLW 0xCC
        instr_mem[2] = {8'h6E, 8'h20};  // MOVWF 0x20
        instr_mem[3] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect write to BSR (0xFE0) with 0x01
        expect_write(12'hFE0, 8'h01);
        // Expect write to WREG (0xFE8) with 0xCC
        expect_write(12'hFE8, 8'hCC);
        // Expect write to file register 0x20 in bank 1 (address 0x120)
        expect_write(12'h120, 8'hCC);

        wait_for_writes(3, 500);

        $display("PASS: write_to_ext - Extended memory write verified");
    endtask

    // Scenario: data_bus_active - Verify data bus strobe and write enable during write
    task automatic test_data_bus_active;
        $display("TEST: data_bus_active - Verifying data bus strobe and write enable");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0x42  -> WREG = 0x42
        // MOVWF 0x30  -> File register 0x30 = WREG
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'h42};  // MOVLW 0x42
        instr_mem[1] = {8'h6E, 8'h30};  // MOVWF 0x30
        instr_mem[2] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Monitor for strobe and write enable during the write phase
        fork
            begin
                // Wait for the write to WREG
                @(posedge clk_i);
                while (!(dwb_stb_o && dwb_we_o && dwb_adr_o == 12'hFE8)) begin
                    @(posedge clk_i);
                end
                // Check that strobe and write enable are asserted
                if (!dwb_stb_o) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: dwb_stb_o not asserted during write to WREG");
                end
                if (!dwb_we_o) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: dwb_we_o not asserted during write to WREG");
                end
                $display("  WREG write: dwb_stb_o=%b dwb_we_o=%b - OK", dwb_stb_o, dwb_we_o);
            end
            begin
                // Wait for the write to file register 0x30
                @(posedge clk_i);
                while (!(dwb_stb_o && dwb_we_o && dwb_adr_o == 12'h030)) begin
                    @(posedge clk_i);
                end
                // Check that strobe and write enable are asserted
                if (!dwb_stb_o) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: dwb_stb_o not asserted during write to file register");
                end
                if (!dwb_we_o) begin
                    $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] data_bus_active: dwb_we_o not asserted during write to file register");
                end
                $display("  File register write: dwb_stb_o=%b dwb_we_o=%b - OK", dwb_stb_o, dwb_we_o);
            end
        join

        // Also verify the data values
        expect_write(12'hFE8, 8'h42);
        expect_write(12'h030, 8'h42);

        wait_for_writes(2, 500);

        $display("PASS: data_bus_active - Data bus strobe and write enable verified");
    endtask

    // Scenario: Multiple consecutive writes
    task automatic test_multiple_writes;
        $display("TEST: Multiple consecutive writes to different registers");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0x11  -> WREG = 0x11
        // MOVWF 0x40  -> File 0x40 = 0x11
        // MOVLW 0x22  -> WREG = 0x22
        // MOVWF 0x41  -> File 0x41 = 0x22
        // MOVLW 0x33  -> WREG = 0x33
        // MOVWF 0x42  -> File 0x42 = 0x33
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'h11};  // MOVLW 0x11
        instr_mem[1] = {8'h6E, 8'h40};  // MOVWF 0x40
        instr_mem[2] = {8'h0E, 8'h22};  // MOVLW 0x22
        instr_mem[3] = {8'h6E, 8'h41};  // MOVWF 0x41
        instr_mem[4] = {8'h0E, 8'h33};  // MOVLW 0x33
        instr_mem[5] = {8'h6E, 8'h42};  // MOVWF 0x42
        instr_mem[6] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect writes in order
        expect_write(12'hFE8, 8'h11);  // WREG = 0x11
        expect_write(12'h040, 8'h11);  // File 0x40 = 0x11
        expect_write(12'hFE8, 8'h22);  // WREG = 0x22
        expect_write(12'h041, 8'h22);  // File 0x41 = 0x22
        expect_write(12'hFE8, 8'h33);  // WREG = 0x33
        expect_write(12'h042, 8'h33);  // File 0x42 = 0x33

        wait_for_writes(6, 1000);

        $display("PASS: Multiple consecutive writes verified");
    endtask

    // Scenario: Write to special function registers
    task automatic test_write_to_sfr;
        $display("TEST: Write to special function registers");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0xAB  -> WREG = 0xAB
        // MOVWF FSR0L -> FSR0L = 0xAB (address 0xFE9)
        // MOVLW 0xCD  -> WREG = 0xCD
        // MOVWF FSR0H -> FSR0H = 0xCD (address 0xFEA)
        // MOVLW 0xEF  -> WREG = 0xEF
        // MOVWF FSR1L -> FSR1L = 0xEF (address 0xFE1)
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'hAB};  // MOVLW 0xAB
        instr_mem[1] = {8'h6E, 8'hE9};  // MOVWF 0xFE9 (FSR0L)
        instr_mem[2] = {8'h0E, 8'hCD};  // MOVLW 0xCD
        instr_mem[3] = {8'h6E, 8'hEA};  // MOVWF 0xFEA (FSR0H)
        instr_mem[4] = {8'h0E, 8'hEF};  // MOVLW 0xEF
        instr_mem[5] = {8'h6E, 8'hE1};  // MOVWF 0xFE1 (FSR1L)
        instr_mem[6] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect writes
        expect_write(12'hFE8, 8'hAB);  // WREG
        expect_write(12'hFE9, 8'hAB);  // FSR0L
        expect_write(12'hFE8, 8'hCD);  // WREG
        expect_write(12'hFEA, 8'hCD);  // FSR0H
        expect_write(12'hFE8, 8'hEF);  // WREG
        expect_write(12'hFE1, 8'hEF);  // FSR1L

        wait_for_writes(6, 1000);

        $display("PASS: Write to special function registers verified");
    endtask

    // Scenario: Write using indirect addressing (INDF)
    task automatic test_write_indirect;
        $display("TEST: Write using indirect addressing via INDF0");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0x10  -> WREG = 0x10
        // MOVWF FSR0H -> FSR0H = 0x10 (high byte of indirect address)
        // MOVLW 0x00  -> WREG = 0x00
        // MOVWF FSR0L -> FSR0L = 0x00 (low byte of indirect address)
        // MOVLW 0x77  -> WREG = 0x77
        // MOVWF INDF0 -> Write 0x77 to address pointed by FSR0 (0x1000)
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'h10};  // MOVLW 0x10
        instr_mem[1] = {8'h6E, 8'hEA};  // MOVWF 0xFEA (FSR0H)
        instr_mem[2] = {8'h0E, 8'h00};  // MOVLW 0x00
        instr_mem[3] = {8'h6E, 8'hE9};  // MOVWF 0xFE9 (FSR0L)
        instr_mem[4] = {8'h0E, 8'h77};  // MOVLW 0x77
        instr_mem[5] = {8'h6E, 8'hEF};  // MOVWF 0xFEF (INDF0)
        instr_mem[6] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect writes
        expect_write(12'hFE8, 8'h10);  // WREG = 0x10
        expect_write(12'hFEA, 8'h10);  // FSR0H = 0x10
        expect_write(12'hFE8, 8'h00);  // WREG = 0x00
        expect_write(12'hFE9, 8'h00);  // FSR0L = 0x00
        expect_write(12'hFE8, 8'h77);  // WREG = 0x77
        // INDF0 write: address = {FSR0H, FSR0L} = 0x1000
        // In 12-bit data space, lower 12 bits = 0x000
        expect_write(12'h000, 8'h77);  // INDF0 write

        wait_for_writes(6, 1000);

        $display("PASS: Write using indirect addressing verified");
    endtask

    // Scenario: Write with pre-increment addressing
    task automatic test_write_preinc;
        $display("TEST: Write using pre-increment addressing");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0x02  -> WREG = 0x02
        // MOVWF FSR0H -> FSR0H = 0x02
        // MOVLW 0x00  -> WREG = 0x00
        // MOVWF FSR0L -> FSR0L = 0x00
        // MOVLW 0x55  -> WREG = 0x55
        // MOVWF PREINC0 -> FSR0++, then write to new address
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'h02};  // MOVLW 0x02
        instr_mem[1] = {8'h6E, 8'hEA};  // MOVWF 0xFEA (FSR0H)
        instr_mem[2] = {8'h0E, 8'h00};  // MOVLW 0x00
        instr_mem[3] = {8'h6E, 8'hE9};  // MOVWF 0xFE9 (FSR0L)
        instr_mem[4] = {8'h0E, 8'h55};  // MOVLW 0x55
        instr_mem[5] = {8'h6E, 8'hEC};  // MOVWF 0xFEC (PREINC0)
        instr_mem[6] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect writes
        expect_write(12'hFE8, 8'h02);  // WREG = 0x02
        expect_write(12'hFEA, 8'h02);  // FSR0H = 0x02
        expect_write(12'hFE8, 8'h00);  // WREG = 0x00
        expect_write(12'hFE9, 8'h00);  // FSR0L = 0x00
        expect_write(12'hFE8, 8'h55);  // WREG = 0x55
        // PREINC0: FSR0 increments first, then write
        // FSR0 was 0x0200, becomes 0x0201, write to 0x201
        // Also expect write to FSR0L (updated to 0x01)
        expect_write(12'hFE9, 8'h01);  // FSR0L updated to 0x01
        expect_write(12'h201, 8'h55);  // Write to incremented address

        wait_for_writes(7, 1000);

        $display("PASS: Write using pre-increment addressing verified");
    endtask

    // Scenario: Write with post-increment addressing
    task automatic test_write_postinc;
        $display("TEST: Write using post-increment addressing");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0x03  -> WREG = 0x03
        // MOVWF FSR0H -> FSR0H = 0x03
        // MOVLW 0x00  -> WREG = 0x00
        // MOVWF FSR0L -> FSR0L = 0x00
        // MOVLW 0xAA  -> WREG = 0xAA
        // MOVWF POSTINC0 -> Write to current address, then FSR0++
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'h03};  // MOVLW 0x03
        instr_mem[1] = {8'h6E, 8'hEA};  // MOVWF 0xFEA (FSR0H)
        instr_mem[2] = {8'h0E, 8'h00};  // MOVLW 0x00
        instr_mem[3] = {8'h6E, 8'hE9};  // MOVWF 0xFE9 (FSR0L)
        instr_mem[4] = {8'h0E, 8'hAA};  // MOVLW 0xAA
        instr_mem[5] = {8'h6E, 8'hEE};  // MOVWF 0xFEE (POSTINC0)
        instr_mem[6] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect writes
        expect_write(12'hFE8, 8'h03);  // WREG = 0x03
        expect_write(12'hFEA, 8'h03);  // FSR0H = 0x03
        expect_write(12'hFE8, 8'h00);  // WREG = 0x00
        expect_write(12'hFE9, 8'h00);  // FSR0L = 0x00
        expect_write(12'hFE8, 8'hAA);  // WREG = 0xAA
        // POSTINC0: Write to current address (0x300), then increment FSR0
        expect_write(12'h300, 8'hAA);  // Write to current address
        expect_write(12'hFE9, 8'h01);  // FSR0L updated to 0x01

        wait_for_writes(7, 1000);

        $display("PASS: Write using post-increment addressing verified");
    endtask

    // Scenario: Write with post-decrement addressing
    task automatic test_write_postdec;
        $display("TEST: Write using post-decrement addressing");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0x04  -> WREG = 0x04
        // MOVWF FSR0H -> FSR0H = 0x04
        // MOVLW 0x01  -> WREG = 0x01
        // MOVWF FSR0L -> FSR0L = 0x01
        // MOVLW 0xBB  -> WREG = 0xBB
        // MOVWF POSTDEC0 -> Write to current address, then FSR0--
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'h04};  // MOVLW 0x04
        instr_mem[1] = {8'h6E, 8'hEA};  // MOVWF 0xFEA (FSR0H)
        instr_mem[2] = {8'h0E, 8'h01};  // MOVLW 0x01
        instr_mem[3] = {8'h6E, 8'hE9};  // MOVWF 0xFE9 (FSR0L)
        instr_mem[4] = {8'h0E, 8'hBB};  // MOVLW 0xBB
        instr_mem[5] = {8'h6E, 8'hED};  // MOVWF 0xFED (POSTDEC0)
        instr_mem[6] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect writes
        expect_write(12'hFE8, 8'h04);  // WREG = 0x04
        expect_write(12'hFEA, 8'h04);  // FSR0H = 0x04
        expect_write(12'hFE8, 8'h01);  // WREG = 0x01
        expect_write(12'hFE9, 8'h01);  // FSR0L = 0x01
        expect_write(12'hFE8, 8'hBB);  // WREG = 0xBB
        // POSTDEC0: Write to current address (0x401), then decrement FSR0
        expect_write(12'h401, 8'hBB);  // Write to current address
        expect_write(12'hFE9, 8'h00);  // FSR0L updated to 0x00

        wait_for_writes(7, 1000);

        $display("PASS: Write using post-decrement addressing verified");
    endtask

    // Scenario: Write with PLUSW addressing
    task automatic test_write_plusw;
        $display("TEST: Write using PLUSW addressing");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program:
        // MOVLW 0x05  -> WREG = 0x05
        // MOVWF FSR0H -> FSR0H = 0x05
        // MOVLW 0x10  -> WREG = 0x10
        // MOVWF FSR0L -> FSR0L = 0x10
        // MOVLW 0x03  -> WREG = 0x03 (offset)
        // MOVWF PLUSW0 -> Write to FSR0 + WREG = 0x510 + 0x03 = 0x513
        // GOTO loop
        instr_mem[0] = {8'h0E, 8'h05};  // MOVLW 0x05
        instr_mem[1] = {8'h6E, 8'hEA};  // MOVWF 0xFEA (FSR0H)
        instr_mem[2] = {8'h0E, 8'h10};  // MOVLW 0x10
        instr_mem[3] = {8'h6E, 8'hE9};  // MOVWF 0xFE9 (FSR0L)
        instr_mem[4] = {8'h0E, 8'h03};  // MOVLW 0x03
        instr_mem[5] = {8'h6E, 8'hEB};  // MOVWF 0xFEB (PLUSW0)
        instr_mem[6] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Expect writes
        expect_write(12'hFE8, 8'h05);  // WREG = 0x05
        expect_write(12'hFEA, 8'h05);  // FSR0H = 0x05
        expect_write(12'hFE8, 8'h10);  // WREG = 0x10
        expect_write(12'hFE9, 8'h10);  // FSR0L = 0x10
        expect_write(12'hFE8, 8'h03);  // WREG = 0x03
        // PLUSW0: Write to FSR0 + WREG = 0x510 + 0x03 = 0x513
        expect_write(12'h513, 8'h03);  // Write to FSR0 + WREG

        wait_for_writes(6, 1000);

        $display("PASS: Write using PLUSW addressing verified");
    endtask

    // Scenario: Verify data bus is not active when no write is expected
    task automatic test_no_spurious_writes;
        $display("TEST: Verify no spurious writes during NOP");
        write_count = 0;
        exp_addr_q.delete();
        exp_data_q.delete();

        // Program: Just NOPs and a GOTO loop
        instr_mem[0] = NOP;
        instr_mem[1] = NOP;
        instr_mem[2] = NOP;
        instr_mem[3] = {8'hEF, 8'h00};  // GOTO 0

        do_reset();

        // Wait for several cycles and check that no writes occur
        // The monitor task will trigger a fatal error if any unexpected write occurs
        wait_cycles(50);

        // If we get here without the monitor task triggering a fatal error,
        // then no spurious writes occurred
        $display("PASS: No spurious writes detected during NOP");
    endtask

    // =========================================================================
    // Main test sequence
    // =========================================================================

    initial begin
        init_signals();

        // Initialize memory models
        for (i = 0; i < 1024; i++) begin
            instr_mem[i] = 16'h0000;
        end
        for (i = 0; i < 4096; i++) begin
            data_mem[i] = 8'h00;
        end

        // Start the bus handlers
        fork
            handle_iwb();
            handle_dwb();
            monitor_dwb_write();
        join_none

        // Run all test scenarios
        test_write_to_wreg();
        test_write_to_file();
        test_write_to_ext();
        test_data_bus_active();
        test_multiple_writes();
        test_write_to_sfr();
        test_write_indirect();
        test_write_preinc();
        test_write_postinc();
        test_write_postdec();
        test_write_plusw();
        test_no_spurious_writes();

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_DATA_MEMORY_WRITE]");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_DATA_MEMORY_WRITE] Global timeout reached");
    end

endmodule
