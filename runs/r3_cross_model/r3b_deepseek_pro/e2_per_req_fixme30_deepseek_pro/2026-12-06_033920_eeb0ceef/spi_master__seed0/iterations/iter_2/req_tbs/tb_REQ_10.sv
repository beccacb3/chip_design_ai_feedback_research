// Testbench for spi_master - REQ_10: data port drives output buffer when read is asserted, otherwise high-impedance
// Uses Icarus Verilog compatible SystemVerilog constructs

module tb_REQ_10;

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

    // Testbench control signals for bidirectional data bus
    logic [WORD_LEN-1:0] tb_data_drive;
    logic tb_data_enable;

    // Bidirectional data bus implementation
    assign data = tb_data_enable ? tb_data_drive : {WORD_LEN{1'bz}};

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
    task automatic apply_reset;
        rst = 1'b1;
        repeat(4) @(posedge clk);
        rst = 1'b0;
        repeat(2) @(posedge clk);
    endtask

    // Task to write data to DUT buffer
    task automatic write_data(input [WORD_LEN-1:0] value);
        // Wait until buffer is empty
        while (buffempty !== 1'b1) begin
            @(posedge clk);
        end
        // Drive data and assert wr
        tb_data_drive = value;
        tb_data_enable = 1'b1;
        wr = 1'b1;
        @(posedge clk);
        wr = 1'b0;
        tb_data_enable = 1'b0;
        @(posedge clk);
    endtask

    // Task to wait for character received
    task automatic wait_for_char_received;
        logic prev_charreceived;
        integer timeout_count;
        prev_charreceived = charreceived;
        timeout_count = 0;
        // Wait for charreceived to toggle, with timeout
        while ((charreceived === prev_charreceived) && (timeout_count < 10000)) begin
            @(posedge clk);
            timeout_count = timeout_count + 1;
        end
        if (timeout_count >= 10000) begin
            $fatal(1, "FAIL: [REQ_10] Timeout waiting for charreceived to toggle");
        end
    endtask

    // Main test sequence
    initial begin
        // Loop variable declared before use
        integer i;

        // Initialize all signals
        clk = 1'b0;
        rst = 1'b0;
        wr = 1'b0;
        rd = 1'b0;
        prescaller = 3'b000;
        lsbfirst = 1'b0;
        mode = 2'b00;
        miso = 1'b0;
        res_senderr = 1'b0;
        tb_data_drive = {WORD_LEN{1'b0}};
        tb_data_enable = 1'b0;

        // Apply reset
        apply_reset();

        $display("=== REQ_10: Data port output buffer drive test ===");

        // Test 1: read_inactive - When rd is not asserted, data port should be high-impedance
        $display("Test 1: read_inactive - data port should be high-impedance when rd=0");
        begin
            logic [WORD_LEN-1:0] test_data;
            test_data = 8'hA5;

            // Write data to DUT
            write_data(test_data);

            // Wait for transmission to complete
            wait_for_char_received();

            // Ensure rd is not asserted
            rd = 1'b0;
            tb_data_enable = 1'b0;
            @(posedge clk);
            #1;

            // Check that data bus is not being driven by DUT
            // Drive bus to known value and check for contention
            tb_data_enable = 1'b1;
            tb_data_drive = 8'hFF;
            #1;
            if (data !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_10] read_inactive: DUT is driving data bus when rd=0 (bus value: %h, expected 0xFF)", data);
            end
            tb_data_enable = 1'b0;
            @(posedge clk);
        end

        // Test 2: read_active - When rd is asserted, data port should drive output buffer contents
        $display("Test 2: read_active - data port should drive output buffer when rd=1");
        begin
            logic [WORD_LEN-1:0] test_data;
            logic [WORD_LEN-1:0] read_data;
            test_data = 8'h5A;

            // Write data to DUT
            write_data(test_data);

            // Wait for transmission to complete
            wait_for_char_received();

            // Now assert rd and check data bus
            tb_data_enable = 1'b0;  // Release bus
            rd = 1'b1;
            @(posedge clk);
            #1;  // Allow time for DUT to drive

            // Sample the data bus - DUT should be driving the received data
            read_data = data;

            // Check that data is not unknown (DUT is driving)
            if (^read_data === 1'bx) begin
                $fatal(1, "FAIL: [REQ_10] read_active: DUT is not driving data bus when rd=1 (data is X)");
            end

            $display("  read_active: DUT drives data bus with value 0x%h", read_data);

            // Deassert rd
            rd = 1'b0;
            @(posedge clk);
            #1;

            // After rd deassertion, bus should be high-Z again
            tb_data_enable = 1'b1;
            tb_data_drive = 8'hFF;
            #1;
            if (data !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_10] read_active: DUT continues to drive data bus after rd deasserted (bus value: %h, expected 0xFF)", data);
            end
            tb_data_enable = 1'b0;
            @(posedge clk);
        end

        // Test 3: Multiple read cycles - verify consistent behavior
        $display("Test 3: Multiple read cycles");
        begin
            logic [WORD_LEN-1:0] test_data1;
            logic [WORD_LEN-1:0] test_data2;
            logic [WORD_LEN-1:0] read_data1;
            logic [WORD_LEN-1:0] read_data2;

            test_data1 = 8'h3C;
            test_data2 = 8'hC3;

            // First transaction
            write_data(test_data1);
            wait_for_char_received();

            // Read first data
            rd = 1'b1;
            @(posedge clk);
            #1;
            read_data1 = data;
            if (^read_data1 === 1'bx) begin
                $fatal(1, "FAIL: [REQ_10] multiple_reads: DUT not driving data bus on first read (data is X)");
            end
            rd = 1'b0;
            @(posedge clk);

            // Second transaction
            write_data(test_data2);
            wait_for_char_received();

            // Read second data
            rd = 1'b1;
            @(posedge clk);
            #1;
            read_data2 = data;
            if (^read_data2 === 1'bx) begin
                $fatal(1, "FAIL: [REQ_10] multiple_reads: DUT not driving data bus on second read (data is X)");
            end
            rd = 1'b0;
            @(posedge clk);

            $display("  Multiple reads: first=0x%h, second=0x%h", read_data1, read_data2);
        end

        // Test 4: Read when no data has been received (buffer empty)
        $display("Test 4: Read when buffer empty");
        begin
            logic [WORD_LEN-1:0] empty_read;

            // Apply reset to clear everything
            apply_reset();

            // Assert rd when buffer should be empty
            rd = 1'b1;
            @(posedge clk);
            #1;

            // DUT should still drive the bus (output buffer exists, even if empty)
            empty_read = data;
            if (^empty_read === 1'bx) begin
                $fatal(1, "FAIL: [REQ_10] empty_buffer_read: DUT not driving data bus when rd=1 even with empty buffer (data is X)");
            end
            $display("  Empty buffer read: DUT drives 0x%h", empty_read);

            rd = 1'b0;
            @(posedge clk);
        end

        // Test 5: Verify high-impedance during active transmission (busy state)
        $display("Test 5: High-impedance during transmission (rd=0)");
        begin
            apply_reset();

            // Write data to start transmission
            tb_data_drive = 8'hAA;
            tb_data_enable = 1'b1;
            wr = 1'b1;
            @(posedge clk);
            wr = 1'b0;
            tb_data_enable = 1'b0;

            // Wait a few cycles to be in the middle of transmission
            repeat(5) @(posedge clk);

            // Check that data bus is high-Z (rd is 0)
            rd = 1'b0;
            tb_data_enable = 1'b1;
            tb_data_drive = 8'h55;
            #1;
            if (data !== 8'h55) begin
                $fatal(1, "FAIL: [REQ_10] transmission_hiz: DUT is driving data bus during transmission when rd=0 (bus value: %h, expected 0x55)", data);
            end
            tb_data_enable = 1'b0;

            // Wait for transmission to complete
            wait_for_char_received();
            @(posedge clk);
        end

        // Test 6: Read during transmission (rd asserted while busy)
        $display("Test 6: Read during transmission");
        begin
            logic [WORD_LEN-1:0] busy_read;

            apply_reset();

            // Write data to start transmission
            tb_data_drive = 8'h99;
            tb_data_enable = 1'b1;
            wr = 1'b1;
            @(posedge clk);
            wr = 1'b0;
            tb_data_enable = 1'b0;

            // Wait a few cycles
            repeat(5) @(posedge clk);

            // Assert rd during transmission
            rd = 1'b1;
            @(posedge clk);
            #1;

            // DUT should drive the bus with current output buffer contents
            busy_read = data;
            if (^busy_read === 1'bx) begin
                $fatal(1, "FAIL: [REQ_10] read_during_busy: DUT not driving data bus when rd=1 during transmission (data is X)");
            end
            $display("  Read during busy: DUT drives 0x%h", busy_read);

            rd = 1'b0;
            @(posedge clk);

            // Wait for completion
            wait_for_char_received();
            @(posedge clk);
        end

        // Test 7: Toggle rd multiple times to verify bus release and drive
        $display("Test 7: Toggle rd to verify bus release and drive");
        begin
            apply_reset();

            // Write data
            write_data(8'h42);
            wait_for_char_received();

            // Toggle rd several times
            for (i = 0; i < 3; i = i + 1) begin
                // Assert rd - DUT should drive
                rd = 1'b1;
                @(posedge clk);
                #1;
                if (^data === 1'bx) begin
                    $fatal(1, "FAIL: [REQ_10] rd_toggle: DUT not driving data bus on rd assertion (iteration %0d, data is X)", i);
                end

                // Deassert rd - DUT should release
                rd = 1'b0;
                @(posedge clk);
                #1;
                tb_data_enable = 1'b1;
                tb_data_drive = 8'hFF;
                #1;
                if (data !== 8'hFF) begin
                    $fatal(1, "FAIL: [REQ_10] rd_toggle: DUT not releasing data bus on rd deassertion (iteration %0d, bus value: %h, expected 0xFF)", i);
                end
                tb_data_enable = 1'b0;
                @(posedge clk);
            end
        end

        $display("PASS: [REQ_10]");
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Timeout watchdog
    initial begin
        #100000;
        $fatal(1, "FAIL: [REQ_10] Simulation timeout - tests did not complete");
    end

endmodule
