module tb_i2c_slave_model;

    // Parameters
    localparam I2C_ADR = 7'b001_0000; // Address of the slave
    localparam MEM_SIZE = 4;          // Size of internal memory

    // DUT signals
    reg scl;
    tri sda; // Inout signal for SDA
    reg sda_reg; // Internal register to drive SDA
    wire sda_out;

    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Internal signals
    reg [7:0] mem [0:MEM_SIZE-1]; // Internal memory
    reg [7:0] expected_data;       // Expected data for checks
    reg [7:0] mem_addr;            // Memory address to read/write
    reg [7:0] data_in;             // Data to write
    reg [7:0] data_out;            // Data read from memory

    // Continuous assignment to drive SDA
    assign sda = sda_reg ? 1'bz : 1'b0; // Drive SDA low when sda_reg is 0

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // Generate clock with 10 time units period
    end

    // Test procedure
    initial begin
        // Initialize memory
        mem[0] = 8'hAA;
        mem[1] = 8'hBB;
        mem[2] = 8'hCC;
        mem[3] = 8'hDD;

        // Initialize SDA to high
        sda_reg = 1'b1;

        // Test sequence
        test_write();
        test_read();
        test_address_mismatch();
        test_invalid_start_stop();
        
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to perform a write operation
    task test_write();
        // Start condition
        drive_sda(0);
        #10; // Wait for SCL to be high
        drive_sda(1);
        #10;

        // Send address with write bit
        send_address(I2C_ADR << 1);
        // Send memory address
        send_memory_address(8'h01);
        
        // Check for acknowledgment after memory address
        #10; // Wait for DUT to process
        if (sda_out !== 1'b0) begin
            $fatal(1, "FAIL: No ACK after memory address");
        end

        // Send data
        send_data(8'hFF);

        // Check memory
        if (mem[1] !== 8'hFF) begin
            $fatal(1, "FAIL: Write operation failed, expected 0xFF at address 1");
        end
    endtask

    // Task to perform a read operation
    task test_read();
        // Start condition
        drive_sda(0);
        #10; // Wait for SCL to be high
        drive_sda(1);
        #10;

        // Send address with read bit
        send_address((I2C_ADR << 1) | 1);
        // Send memory address
        send_memory_address(8'h01);
        
        // Check for acknowledgment after memory address
        #10; // Wait for DUT to process
        if (sda_out !== 1'b0) begin
            $fatal(1, "FAIL: No ACK after memory address in read");
        end

        // Read data
        data_out = mem[1]; // Prepare data to send
        #10; // Wait for SCL to be high

        // Check if data read is correct
        if (data_out !== 8'hFF) begin
            $fatal(1, "FAIL: Read operation failed, expected 0xFF from address 1");
        end
    endtask

    // Task to test address mismatch
    task test_address_mismatch();
        // Start condition
        drive_sda(0);
        #10; // Wait for SCL to be high
        drive_sda(1);
        #10;

        // Send wrong address
        send_address(7'b000_0000 << 1); // Wrong address
        // Check if no acknowledgment is received
        #10; // Wait for DUT to process
        if (sda_out !== 1'b1) begin
            $fatal(1, "FAIL: Address mismatch did not result in no ACK");
        end
    endtask

    // Task to test invalid start/stop conditions
    task test_invalid_start_stop();
        // Invalid start condition (SDA low while SCL low)
        drive_sda(0);
        #5;
        if (sda_out !== 1'b0) begin
            $fatal(1, "FAIL: Invalid start condition detected incorrectly");
        end

        // Invalid stop condition (SDA high while SCL low)
        drive_sda(1);
        #5;
        if (sda_out !== 1'b1) begin
            $fatal(1, "FAIL: Invalid stop condition detected incorrectly");
        end
    endtask

    // Task to send address
    task send_address(input [7:0] address);
        integer i;
        for (i = 0; i < 8; i++) begin
            drive_sda(address[i]);
            #10; // Wait for SCL to be high
        end
        // Acknowledge
        drive_sda(0);
        #10; // Wait for SCL to be high
        drive_sda(1);
        #10;
    endtask

    // Task to send memory address
    task send_memory_address(input [7:0] address);
        integer i;
        for (i = 0; i < 8; i++) begin
            drive_sda(address[i]);
            #10; // Wait for SCL to be high
        end
        // Acknowledge
        drive_sda(0);
        #10; // Wait for SCL to be high
        drive_sda(1);
        #10;
    endtask

    // Task to send data
    task send_data(input [7:0] data);
        integer i;
        for (i = 0; i < 8; i++) begin
            drive_sda(data[i]);
            #10; // Wait for SCL to be high
        end
        // Acknowledge
        drive_sda(0);
        #10; // Wait for SCL to be high
        drive_sda(1);
        #10;
    endtask

    // Task to drive SDA line
    task drive_sda(input bit value);
        sda_reg = value; // Drive the internal register
        #5; // Hold time
    endtask

endmodule
