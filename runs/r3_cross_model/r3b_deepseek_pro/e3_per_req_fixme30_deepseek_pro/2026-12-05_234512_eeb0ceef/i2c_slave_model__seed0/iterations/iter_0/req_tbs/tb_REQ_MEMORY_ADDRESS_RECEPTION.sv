module tb_REQ_MEMORY_ADDRESS_RECEPTION;

    // DUT parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 16; // Valid memory range 0-15

    // DUT interface
    reg scl;
    wire sda;

    // Testbench control
    reg sda_drive_en;
    reg sda_drive_val;
    assign sda = sda_drive_en ? sda_drive_val : 1'bz;

    // Pull-up modeling
    pullup(sda);

    // DUT instantiation
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    localparam CLK_HALF = 500; // 500ns half period -> 1MHz I2C clock
    initial scl = 1'b1;

    task automatic i2c_clk_pulse;
        #CLK_HALF scl = 1'b0;
        #CLK_HALF scl = 1'b1;
    endtask

    // I2C protocol tasks
    task automatic i2c_start;
        sda_drive_en = 1'b1;
        sda_drive_val = 1'b1;
        #CLK_HALF scl = 1'b1;
        #(CLK_HALF/2) sda_drive_val = 1'b0;
        #(CLK_HALF/2) scl = 1'b0;
        #CLK_HALF;
    endtask

    task automatic i2c_stop;
        sda_drive_en = 1'b1;
        sda_drive_val = 1'b0;
        #CLK_HALF scl = 1'b1;
        #(CLK_HALF/2) sda_drive_val = 1'b1;
        #(CLK_HALF/2) scl = 1'b0;
        #CLK_HALF;
        sda_drive_en = 1'b0;
    endtask

    task automatic i2c_write_byte(input [7:0] data, output ack);
        integer i;
        sda_drive_en = 1'b1;
        for (i = 7; i >= 0; i--) begin
            sda_drive_val = data[i];
            i2c_clk_pulse();
        end
        // Release SDA for ACK
        sda_drive_en = 1'b0;
        #CLK_HALF scl = 1'b1;
        #(CLK_HALF/4);
        ack = sda;
        #(CLK_HALF/4);
        scl = 1'b0;
        #CLK_HALF;
    endtask

    task automatic i2c_read_byte(input ack_to_send, output [7:0] data);
        integer i;
        sda_drive_en = 1'b0;
        for (i = 7; i >= 0; i--) begin
            #CLK_HALF scl = 1'b1;
            #(CLK_HALF/2);
            data[i] = sda;
            #(CLK_HALF/2);
            scl = 1'b0;
            #CLK_HALF;
        end
        // Send ACK/NACK
        sda_drive_en = 1'b1;
        sda_drive_val = ack_to_send;
        #CLK_HALF scl = 1'b1;
        #CLK_HALF;
        scl = 1'b0;
        #CLK_HALF;
        sda_drive_en = 1'b0;
    endtask

    // Helper to check SDA level during ACK phase
    function automatic bit check_ack_phase();
        bit ack_val;
        sda_drive_en = 1'b0;
        #CLK_HALF scl = 1'b1;
        #(CLK_HALF/4);
        ack_val = sda;
        #(CLK_HALF/4);
        scl = 1'b0;
        #CLK_HALF;
        return ack_val;
    endfunction

    // Main test sequence
    initial begin
        bit ack;
        reg [7:0] read_data;
        reg [7:0] mem_addr;

        // Initialize
        sda_drive_en = 1'b0;
        sda_drive_val = 1'b0;
        scl = 1'b1;
        #1000; // Wait for initial stabilization

        $display("=== TEST: REQ_MEMORY_ADDRESS_RECEPTION ===");

        // ------------------------------------------------------------
        // Scenario 1: implemented_memory_address (valid address 0-15)
        // ------------------------------------------------------------
        $display("--- Scenario 1: Valid memory address (0x05) ---");

        // Write operation: Send device address + W
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address write");
        end

        // Send valid memory address (0x05)
        i2c_write_byte(8'h05, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for valid memory address 0x05");
        end

        // Send some data to complete the write
        i2c_write_byte(8'hAA, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for data byte");
        end
        i2c_stop();

        // Verify data was written to address 0x05 by reading back
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address write (read setup)");
        end
        i2c_write_byte(8'h05, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for memory address 0x05 (read setup)");
        end

        // Repeated start for read
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b1}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address read");
        end
        i2c_read_byte(1'b1, read_data); // NACK after last byte
        i2c_stop();

        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Read back data mismatch. Expected 0xAA, got 0x%02h", read_data);
        end
        $display("PASS: Valid memory address 0x05 acknowledged and data stored correctly");

        // ------------------------------------------------------------
        // Scenario 2: acknowledged_out_of_range_address
        // Specification says: "if the address is within the valid
        // memory range (0-15), otherwise it does not acknowledge."
        // Wait - the spec says "does not acknowledge" for out-of-range.
        // But the scenario name says "acknowledged_out_of_range_address".
        // Let's re-read: "transitions to gma_ack, and drives SDA low
        // to acknowledge if the address is within the valid memory
        // range (0-15), otherwise it does not acknowledge."
        // So out-of-range should NOT be acknowledged.
        // The scenario name might be misleading, but we test the
        // behavior: out-of-range address should be NACKed.
        // ------------------------------------------------------------
        $display("--- Scenario 2: Out-of-range memory address (0x10) ---");

        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address write");
        end

        // Send out-of-range memory address (0x10 = 16, which is >= MEM_SIZE)
        i2c_write_byte(8'h10, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected NACK for out-of-range memory address 0x10, but got ACK");
        end
        $display("PASS: Out-of-range memory address 0x10 correctly NACKed");

        // After NACK, master should issue stop
        i2c_stop();

        // ------------------------------------------------------------
        // Scenario 3: rejected_address (another out-of-range test)
        // Test with address 0xFF (far out of range)
        // ------------------------------------------------------------
        $display("--- Scenario 3: Rejected address (0xFF) ---");

        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address write");
        end

        i2c_write_byte(8'hFF, ack);
        if (ack !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected NACK for out-of-range memory address 0xFF, but got ACK");
        end
        $display("PASS: Out-of-range memory address 0xFF correctly NACKed");
        i2c_stop();

        // ------------------------------------------------------------
        // Additional corner case: Boundary addresses
        // ------------------------------------------------------------
        $display("--- Corner case: Boundary address 0x00 ---");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address write");
        end
        i2c_write_byte(8'h00, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for valid boundary address 0x00");
        end
        i2c_write_byte(8'hBB, ack);
        i2c_stop();
        $display("PASS: Boundary address 0x00 acknowledged");

        $display("--- Corner case: Boundary address 0x0F ---");
        i2c_start();
        i2c_write_byte({I2C_ADR, 1'b0}, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for device address write");
        end
        i2c_write_byte(8'h0F, ack);
        if (ack !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for valid boundary address 0x0F");
        end
        i2c_write_byte(8'hCC, ack);
        i2c_stop();
        $display("PASS: Boundary address 0x0F acknowledged");

        // ------------------------------------------------------------
        // All tests passed
        // ------------------------------------------------------------
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
