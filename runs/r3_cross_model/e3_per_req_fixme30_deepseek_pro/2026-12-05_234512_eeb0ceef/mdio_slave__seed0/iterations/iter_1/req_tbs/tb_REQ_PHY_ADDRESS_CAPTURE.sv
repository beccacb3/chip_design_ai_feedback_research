`timescale 1ns / 1ps

module tb_REQ_PHY_ADDRESS_CAPTURE;

    // DUT signals
    reg        reset;
    reg        mdc;
    wire       mdio;
    reg  [4:0] dev_addr;
    wire [4:0] reg_addr;
    wire       reg_read;
    wire       reg_write;
    wire [15:0] reg_dout;
    reg  [15:0] reg_din;

    // Testbench control signals for mdio bidirectional
    reg        tb_mdio_drive;
    reg        tb_mdio_val;
    wire       mdio_in;
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;
    assign mdio_in = mdio;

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
    localparam OPCODE_BITS   = 2;
    localparam PHY_ADDR_BITS = 5;
    localparam REG_ADDR_BITS = 5;
    localparam TA_BITS       = 2;
    localparam DATA_BITS     = 16;

    // Opcodes
    localparam [1:0] OP_WRITE = 2'b01;
    localparam [1:0] OP_READ  = 2'b10;

    // Clock generation
    localparam CLK_PERIOD = 20; // 50 MHz
    initial mdc = 1'b0;
    always #(CLK_PERIOD/2) mdc = ~mdc;

    // Task: drive a single bit on MDIO
    task drive_mdio_bit(input logic val);
        tb_mdio_drive = 1'b1;
        tb_mdio_val   = val;
        @(negedge mdc);
    endtask

    // Task: release MDIO (for turnaround or idle)
    task release_mdio;
        tb_mdio_drive = 1'b0;
        @(negedge mdc);
    endtask

    // Task: sample MDIO value (during turnaround or read)
    task sample_mdio(output logic val);
        @(posedge mdc);
        val = mdio_in;
    endtask

    // Task: send preamble (32 ones)
    task send_preamble;
        for (int i = 0; i < PREAMBLE_BITS; i++) begin
            drive_mdio_bit(1'b1);
        end
    endtask

    // Task: send start of frame (01)
    task send_start;
        drive_mdio_bit(1'b0);
        drive_mdio_bit(1'b1);
    endtask

    // Task: send opcode
    task send_opcode(input [1:0] op);
        drive_mdio_bit(op[1]);
        drive_mdio_bit(op[0]);
    endtask

    // Task: send 5-bit address (MSB first)
    task send_phy_addr(input [4:0] addr);
        for (int i = 4; i >= 0; i--) begin
            drive_mdio_bit(addr[i]);
        end
    endtask

    // Task: send 5-bit register address (MSB first)
    task send_reg_addr(input [4:0] addr);
        for (int i = 4; i >= 0; i--) begin
            drive_mdio_bit(addr[i]);
        end
    endtask

    // Task: send turnaround for write (10)
    task send_ta_write;
        drive_mdio_bit(1'b1);
        drive_mdio_bit(1'b0);
    endtask

    // Task: send turnaround for read (Z0) - master releases first bit, drives second
    task send_ta_read;
        // First bit: master releases, slave may drive
        release_mdio;
        // Second bit: master drives 0
        drive_mdio_bit(1'b0);
    endtask

    // Task: send 16-bit data (MSB first)
    task send_data(input [15:0] data);
        for (int i = 15; i >= 0; i--) begin
            drive_mdio_bit(data[i]);
        end
    endtask

    // Task: read 16-bit data from MDIO (MSB first)
    task read_data(output [15:0] data);
        logic bit_val;
        data = 16'h0000;
        for (int i = 15; i >= 0; i--) begin
            sample_mdio(bit_val);
            data[i] = bit_val;
        end
    endtask

    // Task: perform a complete write frame
    task do_write_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, input [15:0] data);
        send_preamble;
        send_start;
        send_opcode(OP_WRITE);
        send_phy_addr(phy_addr);
        send_reg_addr(reg_addr_val);
        send_ta_write;
        send_data(data);
        // Release MDIO after frame
        release_mdio;
    endtask

    // Task: perform a complete read frame, returns captured data
    task do_read_frame(input [4:0] phy_addr, input [4:0] reg_addr_val, output [15:0] data);
        send_preamble;
        send_start;
        send_opcode(OP_READ);
        send_phy_addr(phy_addr);
        send_reg_addr(reg_addr_val);
        send_ta_read;
        read_data(data);
        // Release MDIO after frame
        release_mdio;
    endtask

    // Task: apply reset
    task apply_reset;
        reset = 1'b1;
        @(posedge mdc);
        reset = 1'b0;
        @(posedge mdc);
    endtask

    // Task: wait a few cycles
    task wait_cycles(input int n);
        repeat (n) @(posedge mdc);
    endtask

    // Task: check that reg_read or reg_write pulsed during a window
    // We sample over several cycles after the expected assertion point
    task check_signal_pulsed(input logic signal, input string signal_name, input string test_name);
        logic detected;
        detected = 1'b0;
        // Sample over next 20 cycles to catch the pulse
        for (int i = 0; i < 20; i++) begin
            @(posedge mdc);
            if (signal)
                detected = 1'b1;
        end
        if (!detected) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] %s: %s was not asserted when expected", test_name, signal_name);
        end
    endtask

    // Task: check that a signal did NOT pulse during a window
    task check_signal_not_pulsed(input logic signal, input string signal_name, input string test_name);
        logic detected;
        detected = 1'b0;
        for (int i = 0; i < 20; i++) begin
            @(posedge mdc);
            if (signal)
                detected = 1'b1;
        end
        if (detected) begin
            $fatal(1, "FAIL: [REQ_PHY_ADDRESS_CAPTURE] %s: %s was asserted unexpectedly", test_name, signal_name);
        end
    endtask

    // Local variable for captured read data
    reg [15:0] captured_read_data;

    // Initialization
    initial begin
        // Initialize signals
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'h00;
        reg_din = 16'h0000;
        tb_mdio_drive = 1'b0;
        tb_mdio_val = 1'b0;
        captured_read_data = 16'h0000;

        // Apply reset
        apply_reset;

        // ============================================
        // Test 1: phy_addr_shift
        // Verify that phy_add shift register correctly shifts in bits
        // by sending a matching write frame and checking reg_write asserts
        // ============================================
        begin
            $display("Test 1: phy_addr_shift");
            dev_addr = 5'h15; // 10101
            fork
                begin
                    do_write_frame(5'h15, 5'h00, 16'hABCD);
                end
                begin
                    check_signal_pulsed(reg_write, "reg_write", "phy_addr_shift");
                end
            join
            $display("  phy_addr_shift: PASSED");
        end

        // ============================================
        // Test 2: phy_addr_shift_zero
        // Verify shifting with all-zero address
        // ============================================
        begin
            $display("Test 2: phy_addr_shift_zero");
            dev_addr = 5'h00;
            fork
                begin
                    do_write_frame(5'h00, 5'h01, 16'h1234);
                end
                begin
                    check_signal_pulsed(reg_write, "reg_write", "phy_addr_shift_zero");
                end
            join
            $display("  phy_addr_shift_zero: PASSED");
        end

        // ============================================
        // Test 3: phy_addr_capture_start
        // Verify address capture begins at the correct bit position in the frame
        // by sending a matching read frame and checking reg_read asserts
        // ============================================
        begin
            $display("Test 3: phy_addr_capture_start");
            dev_addr = 5'h0A; // 01010
            reg_din = 16'h5A5A;
            fork
                begin
                    do_read_frame(5'h0A, 5'h02, captured_read_data);
                end
                begin
                    check_signal_pulsed(reg_read, "reg_read", "phy_addr_capture_start");
                end
            join
            $display("  phy_addr_capture_start: PASSED");
        end

        // ============================================
        // Test 4: read_address_mismatch
        // Verify that a read with mismatched PHY address is ignored
        // ============================================
        begin
            $display("Test 4: read_address_mismatch");
            dev_addr = 5'h1F; // 11111
            fork
                begin
                    // Send a read frame with non-matching address
                    send_preamble;
                    send_start;
                    send_opcode(OP_READ);
                    send_phy_addr(5'h00); // Mismatch: dev_addr=1F, phy=00
                    send_reg_addr(5'h03);
                    send_ta_read;
                    // Read dummy data to complete frame
                    read_data(captured_read_data);
                    release_mdio;
                end
                begin
                    check_signal_not_pulsed(reg_read, "reg_read", "read_address_mismatch");
                end
            join
            $display("  read_address_mismatch: PASSED");
        end

        // ============================================
        // Test 5: read_address_match
        // Verify that a read with matching PHY address is processed
        // ============================================
        begin
            $display("Test 5: read_address_match");
            dev_addr = 5'h0C; // 01100
            reg_din = 16'h55AA; // Data to be read
            fork
                begin
                    do_read_frame(5'h0C, 5'h04, captured_read_data);
                end
                begin
                    check_signal_pulsed(reg_read, "reg_read", "read_address_match");
                end
            join
            $display("  read_address_match: PASSED");
        end

        // ============================================
        // Test 6: write_address_mismatch
        // Verify that a write with mismatched PHY address is ignored
        // ============================================
        begin
            $display("Test 6: write_address_mismatch");
            dev_addr = 5'h10; // 10000
            fork
                begin
                    do_write_frame(5'h0F, 5'h05, 16'hDEAD); // Mismatch: dev=10, phy=0F
                end
                begin
                    check_signal_not_pulsed(reg_write, "reg_write", "write_address_mismatch");
                end
            join
            $display("  write_address_mismatch: PASSED");
        end

        // ============================================
        // Test 7: write_address_match
        // Verify that a write with matching PHY address is processed
        // ============================================
        begin
            $display("Test 7: write_address_match");
            dev_addr = 5'h1A; // 11010
            fork
                begin
                    do_write_frame(5'h1A, 5'h06, 16'hBEEF);
                end
                begin
                    check_signal_pulsed(reg_write, "reg_write", "write_address_match");
                end
            join
            $display("  write_address_match: PASSED");
        end

        // ============================================
        // Test 8: write_phy_capture_start
        // Verify that PHY address capture starts at the correct position for write
        // ============================================
        begin
            $display("Test 8: write_phy_capture_start");
            dev_addr = 5'h07; // 00111
            fork
                begin
                    do_write_frame(5'h07, 5'h07, 16'hCAFE);
                end
                begin
                    check_signal_pulsed(reg_write, "reg_write", "write_phy_capture_start");
                end
            join
            $display("  write_phy_capture_start: PASSED");
        end

        // ============================================
        // Test 9: post-reset state
        // Verify that after reset, a matching frame still works
        // ============================================
        begin
            $display("Test 9: post-reset state");
            apply_reset;
            dev_addr = 5'h00;
            fork
                begin
                    do_write_frame(5'h00, 5'h00, 16'h0000);
                end
                begin
                    check_signal_pulsed(reg_write, "reg_write", "post_reset_state");
                end
            join
            $display("  post-reset: PASSED");
        end

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_PHY_ADDRESS_CAPTURE]");
        $finish;
    end

endmodule
