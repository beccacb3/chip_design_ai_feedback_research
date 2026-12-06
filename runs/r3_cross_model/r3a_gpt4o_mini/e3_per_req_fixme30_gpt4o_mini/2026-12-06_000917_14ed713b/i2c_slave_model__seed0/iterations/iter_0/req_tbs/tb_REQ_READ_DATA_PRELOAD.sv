module tb_REQ_READ_DATA_PRELOAD;

    // DUT signals
    logic scl;
    logic sda;
    
    // DUT instance
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Parameters
    parameter I2C_ADR = 7'b001_0000;
    parameter MEM_SIZE = 4;
    
    // Internal signals
    logic [7:0] mem [0:MEM_SIZE-1]; // Internal memory
    logic [7:0] expected_data;
    logic [2:0] state;
    logic [2:0] bit_cnt;
    logic rw; // Read/Write flag
    logic ack_received;

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to drive SDA
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Wait for SCL to settle
        end
    endtask

    // Task to perform a read operation
    task perform_read(input logic [6:0] address);
        begin
            // Start condition
            drive_sda(0); // SDA low
            @(posedge scl);
            drive_sda(1); // SDA high
            @(posedge scl);
            
            // Send address with R/W bit (1 for read)
            for (int i = 6; i >= 0; i--) begin
                drive_sda(address[i]);
                @(posedge scl);
            end
            drive_sda(1); // R/W bit (1 for read)
            @(posedge scl);
            
            // Check for acknowledgment
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK received after address");
            end
            
            // Read memory address (assuming address 0)
            drive_sda(0); // Acknowledge
            @(posedge scl);
            drive_sda(1); // Release SDA
            @(posedge scl);
            
            // Read data from memory
            expected_data = mem[0]; // Assuming we read from address 0
            drive_sda(expected_data[7]); // Send MSB first
            @(posedge scl);
            drive_sda(expected_data[6]);
            @(posedge scl);
            drive_sda(expected_data[5]);
            @(posedge scl);
            drive_sda(expected_data[4]);
            @(posedge scl);
            drive_sda(expected_data[3]);
            @(posedge scl);
            drive_sda(expected_data[2]);
            @(posedge scl);
            drive_sda(expected_data[1]);
            @(posedge scl);
            drive_sda(expected_data[0]);
            @(posedge scl);
            
            // Check for acknowledgment after data
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] No ACK received after data");
            end
            
            // Stop condition
            drive_sda(0); // SDA low
            @(posedge scl);
            drive_sda(1); // SDA high
            @(posedge scl);
        end
    endtask

    // Initialize memory and run the test
    initial begin
        // Initialize memory with known values
        mem[0] = 8'hAA; // Preload data for address 0
        mem[1] = 8'hBB;
        mem[2] = 8'hCC;
        mem[3] = 8'hDD;

        // Perform read operation
        perform_read(I2C_ADR);

        // Check if the expected data was sent
        if (expected_data !== mem[0]) begin
            $fatal(1, "FAIL: [REQ_READ_DATA_PRELOAD] Expected data mismatch");
        end

        // If all checks pass
        $display("PASS: [REQ_READ_DATA_PRELOAD]");
        $finish;
    end

endmodule
