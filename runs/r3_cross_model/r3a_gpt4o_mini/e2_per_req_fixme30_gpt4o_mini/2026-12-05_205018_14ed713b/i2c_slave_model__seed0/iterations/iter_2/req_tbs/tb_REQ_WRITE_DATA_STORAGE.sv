module tb_REQ_WRITE_DATA_STORAGE;

    // Parameters
    localparam I2C_ADR = 7'b001_0000;
    localparam MEM_SIZE = 4;
    
    // DUT Signals
    reg scl;
    wire sda; // Changed to wire for inout compatibility
    reg [7:0] expected_mem [0:MEM_SIZE-1];
    
    // DUT Instance
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock Generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA Control
    assign sda = (sda_out === 1'bz) ? 1'bz : sda_out; // Control SDA line
    reg sda_out; // Internal register to drive SDA

    // Task to drive SDA
    task drive_sda(input bit value);
        begin
            sda_out = value;
            #5; // Wait for half clock period
            sda_out = 1'bz; // Release SDA
        end
    endtask

    // Task to perform a write operation
    task write_data(input [7:0] data, input [1:0] mem_addr);
        begin
            // Start condition
            drive_sda(0); // SDA goes low
            @(posedge scl); // Wait for SCL to go high
            
            // Send address with R/W bit as 0
            drive_sda(I2C_ADR[6:0] << 1); 
            @(posedge scl); // Wait for SCL to go high
            
            // Acknowledge address
            drive_sda(0); // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            
            // Send memory address
            drive_sda(mem_addr);
            @(posedge scl); // Wait for SCL to go high
            
            // Acknowledge memory address
            drive_sda(0); // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            
            // Send data
            drive_sda(data);
            @(posedge scl); // Wait for SCL to go high
            
            // Acknowledge data
            drive_sda(0); // Acknowledge
            @(posedge scl); // Wait for SCL to go high
            
            // Stop condition
            drive_sda(1); // SDA goes high
            #5; // Allow time for stop condition to settle
        end
    endtask

    // Initial block for testing
    initial begin
        // Initialize expected memory
        expected_mem[0] = 8'h00;
        expected_mem[1] = 8'h00;
        expected_mem[2] = 8'h00;
        expected_mem[3] = 8'h00;

        // Write data to memory
        write_data(8'hAA, 2'b00); // Write 0xAA to address 0
        expected_mem[0] = 8'hAA;

        write_data(8'hBB, 2'b01); // Write 0xBB to address 1
        expected_mem[1] = 8'hBB;

        write_data(8'hCC, 2'b10); // Write 0xCC to address 2
        expected_mem[2] = 8'hCC;

        write_data(8'hDD, 2'b11); // Write 0xDD to address 3
        expected_mem[3] = 8'hDD;

        // Check memory contents
        for (int i = 0; i < MEM_SIZE; i++) begin
            if (dut.mem[i] !== expected_mem[i]) begin
                $fatal(1, "FAIL: [REQ_WRITE_DATA_STORAGE] Memory mismatch at address %0d: expected %0h, got %0h", i, expected_mem[i], dut.mem[i]);
            end
        end

        // If all checks pass
        $display("PASS: [REQ_WRITE_DATA_STORAGE]");
        $finish;
    end

endmodule
