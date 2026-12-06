module tb_REQ_START_STOP_DETECTION;

    // DUT signals
    logic scl;
    logic sda;
    
    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Task to simulate SDA signal
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Wait for a clock cycle
        end
    endtask

    // Task to check start condition
    task check_start_condition();
        if (dut.sta !== 1'b1 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Start condition not detected correctly.");
        end
    endtask

    // Task to check stop condition
    task check_stop_condition();
        if (dut.sto !== 1'b1 || dut.sta !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Stop condition not detected correctly.");
        end
    endtask

    // Test sequence
    initial begin
        // Initialize SDA to high
        sda = 1'b1;

        // Test start condition
        @(posedge scl); // Wait for SCL to go high
        drive_sda(1'b0); // SDA goes low
        check_start_condition(); // Check for start condition

        // Test stop condition
        @(posedge scl); // Wait for SCL to go high
        drive_sda(1'b1); // SDA goes high
        check_stop_condition(); // Check for stop condition

        // Test low clock with SDA low
        sda = 1'b0; // Drive SDA low
        @(posedge scl); // Wait for SCL to go high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA low failed.");
        end

        // Test low clock with SDA high
        sda = 1'b1; // Drive SDA high
        @(posedge scl); // Wait for SCL to go high
        if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Low clock with SDA high failed.");
        end

        // Final check for reset condition
        if (dut.i2c_reset !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_START_STOP_DETECTION] Reset condition not asserted.");
        end

        // If all checks pass
        $display("PASS: [REQ_START_STOP_DETECTION]");
        $finish;
    end

endmodule
