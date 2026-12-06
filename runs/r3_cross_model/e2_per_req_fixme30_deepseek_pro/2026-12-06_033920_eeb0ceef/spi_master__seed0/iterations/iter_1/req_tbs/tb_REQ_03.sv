`timescale 1ns / 1ps

module tb_REQ_03;

    // DUT parameters
    localparam WORD_LEN = 8;
    localparam PRESCALLER_SIZE = 8;

    // DUT signals
    logic clk;
    logic rst;
    wire [WORD_LEN-1:0] data;
    logic wr;
    logic rd;
    wire buffempty;
    logic [2:0] prescaller;
    wire sck;
    wire mosi;
    logic miso;
    wire ss;
    logic lsbfirst;
    logic [1:0] mode;
    wire senderr;
    logic res_senderr;
    wire charreceived;

    // Bidirectional data bus
    logic [WORD_LEN-1:0] data_drive;
    logic data_oe;
    assign data = data_oe ? data_drive : {WORD_LEN{1'bz}};

    // DUT instantiation
    spi_master #(
        .WORD_LEN(WORD_LEN),
        .PRESCALLER_SIZE(PRESCALLER_SIZE)
    ) dut (
        .clk(clk),
        .rst(rst),
        .data(data),
        .wr(wr),
        .rd(rd),
        .buffempty(buffempty),
        .prescaller(prescaller),
        .sck(sck),
        .mosi(mosi),
        .miso(miso),
        .ss(ss),
        .lsbfirst(lsbfirst),
        .mode(mode),
        .senderr(senderr),
        .res_senderr(res_senderr),
        .charreceived(charreceived)
    );

    // Clock generation
    always #5 clk = ~clk;

    // Task to apply reset
    task automatic apply_reset();
        rst <= 1'b1;
        wr <= 1'b0;
        rd <= 1'b0;
        res_senderr <= 1'b0;
        data_oe <= 1'b0;
        data_drive <= '0;
        prescaller <= 3'd0;
        lsbfirst <= 1'b0;
        mode <= 2'b00;
        miso <= 1'b0;
        @(posedge clk);
        @(posedge clk);
        rst <= 1'b0;
        @(posedge clk);
    endtask

    // Task to write data to DUT
    task automatic write_data(input logic [WORD_LEN-1:0] value);
        data_oe <= 1'b1;
        data_drive <= value;
        wr <= 1'b1;
        @(posedge clk);
        wr <= 1'b0;
        data_oe <= 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for transmission completion
    task automatic wait_for_idle();
        // Wait until ss goes high and state returns to idle
        while (ss !== 1'b1) begin
            @(posedge clk);
        end
        // Extra cycle for state to settle
        @(posedge clk);
    endtask

    // Task to clear senderr via res_senderr
    task automatic clear_senderr();
        res_senderr <= 1'b1;
        @(posedge clk);
        res_senderr <= 1'b0;
        @(posedge clk);
    endtask

    // Task to check senderr value
    task automatic check_senderr(input logic expected, input string msg);
        if (senderr !== expected) begin
            $fatal(1, "FAIL: [REQ_03] %s: senderr=%b, expected=%b", msg, senderr, expected);
        end
    endtask

    // Task to check buffempty value with optional settling delay
    task automatic check_buffempty(input logic expected, input string msg);
        // Allow time for DUT internal state to update after write
        // The buffempty signal may take an extra cycle to reflect buffer status
        repeat (2) @(posedge clk);
        if (buffempty !== expected) begin
            $fatal(1, "FAIL: [REQ_03] %s: buffempty=%b, expected=%b", msg, buffempty, expected);
        end
    endtask

    // Task to check buffempty immediately (no settling delay)
    task automatic check_buffempty_immediate(input logic expected, input string msg);
        if (buffempty !== expected) begin
            $fatal(1, "FAIL: [REQ_03] %s: buffempty=%b, expected=%b", msg, buffempty, expected);
        end
    endtask

    // Main test sequence
    initial begin
        clk = 1'b0;
        rst = 1'b1;
        wr = 1'b0;
        rd = 1'b0;
        res_senderr = 1'b0;
        data_oe = 1'b0;
        data_drive = '0;
        prescaller = 3'd0;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;

        // Apply reset
        apply_reset();

        // ============================================
        // Test 1: Reset clears senderr
        // ============================================
        $display("Test 1: Reset clears senderr");

        // Verify senderr is 0 after reset
        check_senderr(1'b0, "senderr should be 0 after reset");

        // Write first data (buffer empty, should succeed)
        write_data(8'hA5);
        check_buffempty(1'b0, "buffempty should be 0 after first write");
        check_senderr(1'b0, "senderr should be 0 after successful write");

        // Attempt second write while buffer is full (should trigger senderr)
        write_data(8'h5A);
        check_senderr(1'b1, "senderr should be 1 after write to full buffer");

        // Apply reset and verify senderr clears
        apply_reset();
        check_senderr(1'b0, "senderr should be 0 after reset");

        // ============================================
        // Test 2: res_senderr clears senderr
        // ============================================
        $display("Test 2: res_senderr clears senderr");

        // Write first data
        write_data(8'h3C);
        check_buffempty(1'b0, "buffempty should be 0 after first write");
        check_senderr(1'b0, "senderr should be 0 after successful write");

        // Attempt second write while buffer is full
        write_data(8'hC3);
        check_senderr(1'b1, "senderr should be 1 after write to full buffer");

        // Clear senderr using res_senderr
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after res_senderr pulse");

        // ============================================
        // Test 3: Write when full (senderr assertion)
        // ============================================
        $display("Test 3: Write when full asserts senderr");

        // Apply reset to start clean
        apply_reset();
        check_senderr(1'b0, "senderr should be 0 after reset");
        check_buffempty_immediate(1'b1, "buffempty should be 1 after reset");

        // Write first data
        write_data(8'hAA);
        check_buffempty(1'b0, "buffempty should be 0 after first write");
        check_senderr(1'b0, "senderr should be 0 after first write");

        // Attempt second write while buffer is full
        write_data(8'hBB);
        check_senderr(1'b1, "senderr should be 1 after write to full buffer");

        // Verify senderr stays asserted even after multiple cycles
        @(posedge clk);
        @(posedge clk);
        check_senderr(1'b1, "senderr should remain 1 while buffer is full");

        // Wait for transmission to complete
        wait_for_idle();

        // After transmission, buffer should be empty again
        check_buffempty_immediate(1'b1, "buffempty should be 1 after transmission completes");

        // senderr should still be asserted (it's sticky until cleared)
        check_senderr(1'b1, "senderr should remain 1 after transmission (sticky)");

        // Clear senderr with res_senderr
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after res_senderr pulse");

        // ============================================
        // Test 4: Multiple write-when-full scenarios
        // ============================================
        $display("Test 4: Multiple write-when-full scenarios");

        apply_reset();

        // Fill buffer
        write_data(8'h11);
        check_buffempty(1'b0, "buffempty should be 0 after write");
        check_senderr(1'b0, "senderr should be 0");

        // Write when full - first error
        write_data(8'h22);
        check_senderr(1'b1, "senderr should be 1 after first write-when-full");

        // Clear error
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after clear");

        // Write when full again (buffer still full)
        write_data(8'h33);
        check_senderr(1'b1, "senderr should be 1 after second write-when-full");

        // Clear error again
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after second clear");

        // Wait for transmission to complete
        wait_for_idle();

        // Now buffer is empty, write should succeed without error
        write_data(8'h44);
        check_buffempty(1'b0, "buffempty should be 0 after new write");
        check_senderr(1'b0, "senderr should be 0 after write to empty buffer");

        // ============================================
        // Test 5: Reset clears senderr while transmission in progress
        // ============================================
        $display("Test 5: Reset clears senderr during transmission");

        apply_reset();

        // Fill buffer
        write_data(8'h55);
        check_senderr(1'b0, "senderr should be 0 after write");

        // Write when full to set senderr
        write_data(8'h66);
        check_senderr(1'b1, "senderr should be 1 after write-when-full");

        // Apply reset during transmission
        apply_reset();
        check_senderr(1'b0, "senderr should be 0 after reset during transmission");
        check_buffempty_immediate(1'b1, "buffempty should be 1 after reset");

        // ============================================
        // Test 6: res_senderr only clears senderr, not buffempty
        // ============================================
        $display("Test 6: res_senderr only clears senderr");

        apply_reset();

        // Fill buffer
        write_data(8'h77);
        check_buffempty(1'b0, "buffempty should be 0 after write");

        // Write when full
        write_data(8'h88);
        check_senderr(1'b1, "senderr should be 1");

        // Clear senderr
        clear_senderr();
        check_senderr(1'b0, "senderr should be 0 after clear");

        // Buffer should still be full (transmission not complete)
        check_buffempty_immediate(1'b0, "buffempty should still be 0 after senderr clear");

        // Wait for transmission to complete
        wait_for_idle();
        check_buffempty_immediate(1'b1, "buffempty should be 1 after transmission");

        // ============================================
        // All tests passed
        // ============================================
        $display("PASS: [REQ_03]");
        $finish;
    end

endmodule
