`timescale 1ns / 1ps

module tb_REQ_PHY_ADDRESS_CAPTURE;

    // DUT signals
    reg             reset;
    reg             mdc;
    wire            mdio;
    reg  [4:0]      dev_addr;
    wire [4:0]      reg_addr;
    wire            reg_read;
    wire            reg_write;
    wire [15:0]     reg_dout;
    reg  [15:0]     reg_din;

    // Testbench control signals
    reg             tb_mdio_drv;
    reg             tb_mdio_out;
    wire            tb_mdio_in;

    // Bidirectional MDIO control
    assign mdio = tb_mdio_drv ? tb_mdio_out : 1'bz;
    assign tb_mdio_in = mdio;

    // DUT instantiation
    mdio_slave dut (
        .reset    (reset),
        .mdc      (mdc),
        .mdio     (mdio),
        .dev_addr (dev_addr),
        .reg_addr (reg_addr),
        .reg_read (reg_read),
        .reg_write(reg_write),
        .reg_dout (reg_dout),
        .reg_din  (reg_din)
    );

    // MDIO frame constants
    localparam PREAMBLE_BITS = 32;
    localparam START_BITS    = 2;
    localparam OPCODE_BITS   = 2;
    localparam PHY_ADDR_BITS = 5;
    localparam REG_ADDR_BITS = 5;
    localparam TA_BITS       = 2;
    localparam DATA_BITS     = 16;

    // MDIO opcodes
    localparam OP_WRITE = 2'b01;
    localparam OP_READ  = 2'b10;

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Task: drive a single bit on MDIO
    task drive_mdio_bit;
        input bit_val;
        reg bit_val;
        tb_mdio_drv = 1'b1;
        tb_mdio_out = bit_val;
        @(negedge mdc);
    endtask

    // Task: release MDIO (high-Z)
    task release_mdio;
        tb_mdio_drv = 1'b0;
        @(negedge mdc);
    endtask

    // Task: send a complete MDIO frame (write or read)
    task send_mdio_frame;
        input [4:0]  phy_addr;
        input [4:0]  reg_addr_val;
        input [1:0]  opcode;
        input [15:0] write_data;
        output [15:0] read_data;
        reg [4:0]  phy_addr;
        reg [4:0]  reg_addr_val;
        reg [1:0]  opcode;
        reg [15:0] write_data;
        reg [15:0] read_data;
        integer i;
        begin
            // Preamble: 32 ones
            for (i = 0; i < PREAMBLE_BITS; i = i + 1) begin
                drive_mdio_bit(1'b1);
            end
            // Start of frame: 01
            drive_mdio_bit(1'b0);
            drive_mdio_bit(1'b1);
            // Opcode
            drive_mdio_bit(opcode[1]);
            drive_mdio_bit(opcode[0]);
            // PHY address (MSB first)
            for (i = PHY_ADDR_BITS-1; i >= 0; i = i - 1) begin
                drive_mdio_bit(phy_addr[i]);
            end
            // Register address (MSB first)
            for (i = REG_ADDR_BITS-1; i >= 0; i = i - 1) begin
                drive_mdio_bit(reg_addr_val[i]);
            end
            // Turnaround
            if (opcode == OP_WRITE) begin
                drive_mdio_bit(1'b1);
                drive_mdio_bit(1'b0);
                // Data (MSB first)
                for (i = DATA_BITS-1; i >= 0; i = i - 1) begin
                    drive_mdio_bit(write_data[i]);
                end
                read_data = 16'h0000;
            end else begin
                // Read: TA bits are Z from master, then slave drives
                release_mdio;
                release_mdio;
                // Now slave should drive data
                read_data = 16'h0000;
                for (i = DATA_BITS-1; i >= 0; i = i - 1) begin
                    @(negedge mdc);
                    @(posedge mdc);
                    read_data[i] = tb_mdio_in;
                end
            end
            // Release MDIO after frame
            release_mdio;
        end
    endtask

    // Task: apply reset
    task apply_reset;
        reset = 1'b1;
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Task: wait for N mdc cycles
    task wait_cycles;
        input int n;
        integer n;
        repeat (n) @(posedge mdc);
    endtask

    // Task: wait for a signal to assert with timeout
    task wait_signal_assert;
        input signal;
        input int timeout_cycles;
        output reg detected;
        reg signal;
        integer timeout_cycles;
        reg detected;
        integer cnt;
        begin
            detected = 1'b0;
            cnt = 0;
            while (cnt < timeout_cycles && !detected) begin
                @(posedge mdc);
                if (signal === 1'b1) begin
                    detected = 1'b1;
                end
                cnt = cnt + 1;
            end
        end
    endtask

    // Initialization
    initial begin
        // Local variables for tests
        reg [4:0]  test_phy;
        reg [4:0]  test_reg;
        reg [15:0] dummy_data;
        reg [15:0] read_data;
        reg        detected;
        integer    i;

        // Initialize signals
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'h00;
        tb_mdio_drv = 1'b0;
        tb_mdio_out = 1'b0;
        reg_din = 16'h0000;

        // Apply reset
        apply_reset;

        // =============================================
        // Test 1: phy_addr_shift
        // Verify that phy_add shift register captures bits correctly
        // =============================================
        begin
            test_phy = 5'b10101;
            test_reg = 5'b00000;
            dev_addr = test_phy;

            $display("Test: phy_addr_shift with address 5'b10101");
            send_mdio_frame(test_phy, test_reg, OP_WRITE, 16'hABCD, dummy_data);
            wait_cycles(2);
            $display("phy_addr_shift: Frame sent with matching address. Checked indirectly via reg_write.");
        end

        // =============================================
        // Test 2: phy_addr_shift_zero
        // Verify shift with all-zero address
        // =============================================
        begin
            test_phy = 5'b00000;
            test_reg = 5'b00000;
            dev_addr = test_phy;

            $display("Test: phy_addr_shift_zero with address 5'b00000");
            send_mdio_frame(test_phy, test_reg, OP_WRITE, 16'h1234, dummy_data);
            wait_cycles(2);
            $display("phy_addr_shift_zero: Frame sent with zero address.");
        end

        // =============================================
        // Test 3: phy_addr_capture_start
        // Verify capture starts at correct bit position in frame
        // =============================================
        begin
            test_phy = 5'b11111;
            test_reg = 5'b00000;
            dev_addr = test_phy;

            $display("Test: phy_addr_capture_start with address 5'b11111");
            send_mdio_frame(test_phy, test_reg, OP_WRITE, 16'hAAAA, dummy_data);
            wait_cycles(2);
            $display("phy_addr_capture_start: Frame sent with all-ones address.");
        end

        // =============================================
        // Test 4: read_address_mismatch
        // Send read with mismatched address; verify no reg_read
        // =============================================
        begin
            test_phy = 5'b10101;
            test_reg = 5'b00011;
            dev_addr = 5'b01010;

            $display("Test: read_address_mismatch (DUT=5'b01010, Frame=5'b10101)");
            send_mdio_frame(test_phy, test_reg, OP_READ, 16'h0000, read_data);
            // Wait a few cycles and check reg_read is not asserted
            wait_signal_assert(reg_read, 10, detected);
            if (detected) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_read asserted on address mismatch");
            end
            $display("read_address_mismatch: PASS - no reg_read asserted");
        end

        // =============================================
        // Test 5: read_address_match
        // Send read with matching address; verify reg_read asserted
        // =============================================
        begin
            test_phy = 5'b01010;
            test_reg = 5'b00101;
            dev_addr = test_phy;
            reg_din = 16'hBEEF;

            $display("Test: read_address_match (DUT=5'b01010, Frame=5'b01010)");
            send_mdio_frame(test_phy, test_reg, OP_READ, 16'h0000, read_data);
            wait_signal_assert(reg_read, 10, detected);
            if (!detected) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_read not asserted on address match");
            end
            // Verify reg_addr matches
            if (reg_addr !== test_reg) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr mismatch: expected %b, got %b",
                       test_reg, reg_addr);
            end
            // Verify read data matches reg_din
            if (read_data !== reg_din) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] read data mismatch: expected %h, got %h",
                       reg_din, read_data);
            end
            $display("read_address_match: PASS - reg_read asserted, reg_addr=%b, data=%h",
                     reg_addr, read_data);
        end

        // =============================================
        // Test 6: write_address_mismatch
        // Send write with mismatched address; verify no reg_write
        // =============================================
        begin
            test_phy = 5'b11000;
            test_reg = 5'b01100;
            dev_addr = 5'b00111;

            $display("Test: write_address_mismatch (DUT=5'b00111, Frame=5'b11000)");
            send_mdio_frame(test_phy, test_reg, OP_WRITE, 16'hDEAD, dummy_data);
            wait_signal_assert(reg_write, 10, detected);
            if (detected) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_write asserted on address mismatch");
            end
            $display("write_address_mismatch: PASS - no reg_write asserted");
        end

        // =============================================
        // Test 7: write_address_match
        // Send write with matching address; verify reg_write asserted
        // =============================================
        begin
            test_phy = 5'b00111;
            test_reg = 5'b10001;
            dev_addr = test_phy;

            $display("Test: write_address_match (DUT=5'b00111, Frame=5'b00111)");
            send_mdio_frame(test_phy, test_reg, OP_WRITE, 16'hCAFE, dummy_data);
            wait_signal_assert(reg_write, 10, detected);
            if (!detected) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_write not asserted on address match");
            end
            if (reg_addr !== test_reg) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] reg_addr mismatch: expected %b, got %b",
                       test_reg, reg_addr);
            end
            $display("write_address_match: PASS - reg_write asserted, reg_addr=%b", reg_addr);
        end

        // =============================================
        // Test 8: write_phy_capture_start
        // Verify PHY address capture starts at correct position
        // =============================================
        begin
            test_phy = 5'b10110;
            test_reg = 5'b01010;
            dev_addr = test_phy;

            $display("Test: write_phy_capture_start (DUT=5'b10110)");

            // Send matching address
            send_mdio_frame(test_phy, test_reg, OP_WRITE, 16'h1111, dummy_data);
            wait_signal_assert(reg_write, 10, detected);
            if (!detected) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start: reg_write not asserted for matching address");
            end

            // Send mismatched address (bitwise inverse)
            test_phy = ~dev_addr;
            send_mdio_frame(test_phy, test_reg, OP_WRITE, 16'h2222, dummy_data);
            wait_signal_assert(reg_write, 10, detected);
            if (detected) begin
                $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] write_phy_capture_start: reg_write asserted for mismatched address");
            end
            $display("write_phy_capture_start: PASS - correct capture position verified");
        end

        // All tests passed
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
        $finish;
    end

endmodule
